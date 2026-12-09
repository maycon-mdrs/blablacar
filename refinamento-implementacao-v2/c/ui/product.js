/* Camada de apresentação: aparência de app + fachada Blablacar__*. */
(function () {
  "use strict";

  const TRIP_STATUS = ["open", "full", "ongoing", "finished", "cancelled"];
  const TRIP_LABEL = {
    open: "Aberta",
    full: "Cheia",
    ongoing: "Em andamento",
    finished: "Concluída",
    cancelled: "Cancelada",
  };
  const REQ_STATUS = ["pending", "accepted", "refused", "cancelled_req"];
  const REQ_LABEL = {
    pending: "Pendente",
    accepted: "Aceito",
    refused: "Recusado",
    cancelled_req: "Cancelado",
  };

  /* Carriers concretos 0..N (C4B). A UI descobre ids via *_exists. */
  const MAX_USER = 20;
  const MAX_TRIP = 50;
  const MAX_REQ = 100;

  const state = {
    page: "home",
    me: 1,
    users: new Set(),
    trips: new Set(),
    requests: new Set(),
    userInfo: {},
    tripInfo: {},
    requestInfo: {},
    requestMeta: {},
    tripFilter: "all",
    history: [],
    activity: [],
    toastTimer: null,
  };

  const $ = (id) => document.getElementById(id);
  const root = $("product-shell");

  function esc(value) {
    return String(value ?? "")
      .replaceAll("&", "&amp;")
      .replaceAll("<", "&lt;")
      .replaceAll(">", "&gt;")
      .replaceAll('"', "&quot;");
  }

  function nextId(set) {
    return set.size ? Math.max(...set) + 1 : 1;
  }

  function currentUser() {
    return Number(state.me) || 1;
  }

  function tripStatus(code) {
    return TRIP_STATUS[Number(code)] || "cancelled";
  }

  function requestStatus(code) {
    return REQ_STATUS[Number(code)] || "cancelled_req";
  }

  function tripBadge(code) {
    const key = tripStatus(code);
    return `<span class="status-pill status-${key}">${TRIP_LABEL[key]}</span>`;
  }

  function requestBadge(code) {
    const key = requestStatus(code);
    return `<span class="status-pill status-${key}">${REQ_LABEL[key]}</span>`;
  }

  function showToast(kind, message) {
    const toast = $("product-toast");
    toast.hidden = false;
    toast.className = `product-toast ${kind}`;
    toast.textContent = message;
    clearTimeout(state.toastTimer);
    state.toastTimer = setTimeout(() => {
      toast.hidden = true;
    }, 3600);
  }

  function addActivity(op, args, data, message) {
    const report = data?.report || "failed";
    state.activity.unshift({
      op,
      args,
      report,
      message: message || (report === "ok" ? "Ação concluída." : "A fachada recusou a ação."),
    });
    renderActivity();
  }

  async function callOp(op, args = [], message, options = {}) {
    const silent = !!options.silent;
    let data;
    try {
      const response = await fetch("/op", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ op, args }),
      });
      data = await response.json();
    } catch (error) {
      data = { report: "failed", error: error.message };
    }
    if (!silent) addActivity(op, args, data, message);
    return data;
  }

  async function discoverEntities() {
    const users = new Set();
    const trips = new Set();
    const requests = new Set();
    const jobs = [];
    for (let i = 0; i <= MAX_USER; i += 1) {
      jobs.push(
        callOp("user_exists", [i], null, { silent: true }).then((res) => {
          if (res.report === "ok" && res.out) users.add(i);
        })
      );
    }
    for (let i = 0; i <= MAX_TRIP; i += 1) {
      jobs.push(
        callOp("trip_exists", [i], null, { silent: true }).then((res) => {
          if (res.report === "ok" && res.out) trips.add(i);
        })
      );
    }
    for (let i = 0; i <= MAX_REQ; i += 1) {
      jobs.push(
        callOp("request_exists", [i], null, { silent: true }).then((res) => {
          if (res.report === "ok" && res.out) requests.add(i);
        })
      );
    }
    await Promise.all(jobs);
    state.users = users;
    state.trips = trips;
    state.requests = requests;
    // Drop cache entries that no longer exist on the machine.
    for (const key of Object.keys(state.userInfo)) {
      if (!users.has(Number(key))) delete state.userInfo[key];
    }
    for (const key of Object.keys(state.tripInfo)) {
      if (!trips.has(Number(key))) delete state.tripInfo[key];
    }
    for (const key of Object.keys(state.requestInfo)) {
      if (!requests.has(Number(key))) delete state.requestInfo[key];
    }
    for (const key of Object.keys(state.requestMeta)) {
      if (!requests.has(Number(key))) delete state.requestMeta[key];
    }
  }

  async function resetBackend(keepActivity = true) {
    await fetch("/reset", { method: "POST", body: "{}" });
    state.users.clear();
    state.trips.clear();
    state.requests.clear();
    state.userInfo = {};
    state.tripInfo = {};
    state.requestInfo = {};
    state.requestMeta = {};
    state.history = [];
    if (!keepActivity) state.activity = [];
    addActivity("reset", [], { report: "ok" }, "Estado da fachada reiniciado.");
  }

  async function refreshUser(uu) {
    const verified = await callOp("is_verified", [uu]);
    const score = await callOp("user_score", [uu]);
    state.userInfo[uu] = { verified: !!verified.out, score: score.out ?? 0 };
  }

  async function refreshTrip(tt) {
    const [status, seats, driver, origin, destination, price] = await Promise.all([
      callOp("get_trip_status", [tt]),
      callOp("remaining_seats", [tt]),
      callOp("get_driver", [tt]),
      callOp("get_origin", [tt]),
      callOp("get_destination", [tt]),
      callOp("get_price", [tt]),
    ]);
    state.tripInfo[tt] = {
      status: status.out,
      seats: seats.out,
      driver: driver.out,
      origin: origin.out,
      destination: destination.out,
      price: price.out,
    };
  }

  async function refreshRequest(rq) {
    const [status, seats] = await Promise.all([
      callOp("get_req_status", [rq]),
      callOp("get_req_seats", [rq]),
    ]);
    state.requestInfo[rq] = { status: status.out, seats: seats.out };
  }

  async function refreshHistory() {
    const length = await callOp("history_length", []);
    state.history = [];
    for (let i = 1; i <= Number(length.out || 0); i += 1) {
      const row = await callOp("history_at", [i]);
      state.history.push(row.out);
    }
  }

  async function refreshAll() {
    showToast("meta", "Consultando a fachada…");
    await discoverEntities();
    await Promise.all([...state.users].map(refreshUser));
    await Promise.all([...state.trips].map(refreshTrip));
    await Promise.all([...state.requests].map(refreshRequest));
    await refreshHistory();
    render();
    showToast("ok", "Tudo atualizado a partir da máquina.");
  }

  function renderActivity() {
    const box = $("product-activity");
    if (!box) return;
    if (!state.activity.length) {
      box.innerHTML = `<div class="empty-product">Nenhuma chamada ainda.</div>`;
      return;
    }
    box.innerHTML = state.activity.slice(0, 80).map((item) => `
      <div class="activity-item ${item.report === "ok" ? "" : "fail"}">
        <div>${esc(item.op)}(${esc(item.args.join(", "))}) → <strong>${esc(item.report)}</strong></div>
        <small>${esc(item.message)}</small>
      </div>`).join("");
  }

  function updateNavCounts() {
    $("nav-users-count").textContent = state.users.size;
    $("nav-trips-count").textContent = state.trips.size;
    $("nav-requests-count").textContent = state.requests.size;
    $("metric-users").textContent = state.users.size;
    $("metric-trips").textContent = [...state.trips].filter((tt) => tripStatus(state.tripInfo[tt]?.status) === "open").length;
    $("metric-requests").textContent = [...state.requests].filter((rq) => requestStatus(state.requestInfo[rq]?.status) === "pending").length;
    $("metric-history").textContent = state.history.length;
    $("product-me-avatar").textContent = state.me;
    $("product-me-name").textContent = `Usuário ${state.me}`;
  }

  function empty(message) {
    return `<div class="empty-product">${message}</div>`;
  }

  function renderUserCard(uu) {
    const info = state.userInfo[uu] || {};
    const stars = "★".repeat(Math.max(0, Math.min(5, Number(info.score) || 0))) +
      "☆".repeat(5 - Math.max(0, Math.min(5, Number(info.score) || 0)));
    return `
      <article class="product-card user-card">
        <div class="user-card-main">
          <span class="avatar">${esc(uu)}</span>
          <div>
            <strong>Usuário ${esc(uu)} ${Number(uu) === state.me ? "· você" : ""}</strong>
            <small>${info.verified ? "Perfil verificado" : "Perfil ainda não verificado"}</small>
          </div>
        </div>
        <div class="rating" title="Nota">${stars}</div>
        <div class="card-code">uu=${esc(uu)}</div>
        <div class="card-actions">
          <button type="button" data-user-action="verify" data-uu="${uu}">Verificar perfil</button>
          <button type="button" class="blue-action" data-user-action="score" data-uu="${uu}">Dar nota</button>
          <button type="button" data-user-action="switch" data-uu="${uu}">Usar como sessão</button>
        </div>
      </article>`;
  }

  function renderUsers() {
    const html = state.users.size
      ? [...state.users].sort((a, b) => a - b).map(renderUserCard).join("")
      : empty("Ainda não há usuários.<br><strong>Crie o primeiro usuário</strong> para começar.");
    $("users-grid").innerHTML = html;
  }

  function placeName(value) {
    return `Ponto ${value ?? "—"}`;
  }

  function renderTripCard(tt) {
    const info = state.tripInfo[tt] || {};
    const key = tripStatus(info.status);
    return `
      <article class="product-card clickable trip-card" data-trip-detail="${tt}">
        <div class="product-card-head">
          <div><h3>${placeName(info.origin)} <span class="subtle">para</span> ${placeName(info.destination)}</h3><div class="card-code">tt=${tt} · dd=${info.driver ?? "—"}</div></div>
          ${tripBadge(info.status)}
        </div>
        <div class="route-line"><span>${placeName(info.origin)}</span><span class="arrow">→</span><span>${placeName(info.destination)}</span></div>
        <div class="trip-info-row"><span><strong>${info.seats ?? "—"}</strong> vagas livres</span><span>R$ <strong>${info.price ?? "—"}</strong></span></div>
        <div class="trip-info-row"><span>Motorista ${info.driver ?? "—"}</span><span>${key === "open" ? "Ver detalhes →" : "Abrir viagem →"}</span></div>
      </article>`;
  }

  function renderTrips() {
    const trips = [...state.trips].filter((tt) => {
      return state.tripFilter === "all" || tripStatus(state.tripInfo[tt]?.status) === state.tripFilter;
    });
    const html = trips.length ? trips.sort((a, b) => a - b).map(renderTripCard).join("") : empty("Nenhuma viagem nesta categoria.<br><strong>Publique uma viagem</strong> para ela aparecer aqui.");
    $("trips-grid").innerHTML = html;
  }

  function requestContext(rq) {
    const meta = state.requestMeta[rq] || {};
    return `${meta.passenger ? `Passageiro ${meta.passenger}` : "Passageiro da sessão"} · ${meta.trip ? `viagem ${meta.trip}` : "viagem conhecida"}`;
  }

  function renderRequestCard(rq) {
    const info = state.requestInfo[rq] || {};
    return `
      <article class="product-card request-card">
        <div class="product-card-head"><div><h3>Pedido de carona</h3><div class="card-code">rq=${rq}</div></div>${requestBadge(info.status)}</div>
        <div class="route-line"><span>Pedido ${rq}</span><span class="subtle">·</span><span>${info.seats ?? "—"} assento(s)</span></div>
        <div class="card-code">${esc(requestContext(rq))}</div>
        <div class="card-actions">
          <button type="button" data-request-action="accept" data-rq="${rq}">Aceitar</button>
          <button type="button" class="blue-action" data-request-action="refuse" data-rq="${rq}">Recusar</button>
          <button type="button" class="danger-action" data-request-action="cancel" data-rq="${rq}">Cancelar</button>
          <button type="button" data-request-action="refresh" data-rq="${rq}">Atualizar</button>
        </div>
      </article>`;
  }

  function renderRequests() {
    $("requests-grid").innerHTML = state.requests.size
      ? [...state.requests].sort((a, b) => a - b).map(renderRequestCard).join("")
      : empty("Nenhum pedido nesta sessão.<br><strong>Abra uma viagem</strong> e peça uma carona.");
  }

  function renderHistory() {
    $("history-grid").innerHTML = state.history.length
      ? state.history.map((tt, index) => `
        <div class="history-row"><span class="history-icon">✓</span><div><strong>Viagem concluída</strong><small>Registro ${index + 1} · viagem tt=${tt}</small></div><span class="status-pill status-finished">Concluída</span></div>`).join("")
      : empty("O histórico está vazio.<br><strong>Conclua uma viagem</strong> para criar um registro.");
  }

  function render() {
    updateNavCounts();
    renderUsers();
    renderTrips();
    renderRequests();
    renderHistory();
    renderActivity();
  }

  function setPage(page) {
    state.page = page;
    document.querySelectorAll(".product-nav-item").forEach((item) => {
      item.classList.toggle("active", item.dataset.productPage === page);
    });
    document.querySelectorAll(".product-view").forEach((view) => {
      view.classList.toggle("active", view.dataset.productView === page);
    });
    const labels = {
      home: ["VISÃO GERAL", "Sua rede de caronas", "Uma visão simples do que está acontecendo entre usuários, viagens e pedidos."],
      users: ["COMUNIDADE", "Usuários", "Pessoas que participam desta simulação."],
      trips: ["MOBILIDADE", "Viagens", "Veja os trajetos publicados e acompanhe suas vagas."],
      requests: ["ACOMPANHAMENTO", "Pedidos de carona", "Uma visão dos pedidos feitos para as viagens da sessão."],
      history: ["MEMÓRIA", "Histórico", "Viagens concluídas pela fachada."],
    };
    const [eyebrow, title, subtitle] = labels[page];
    $("product-breadcrumb").textContent = eyebrow;
    $("product-page-title").textContent = title;
    $("product-page-subtitle").textContent = subtitle;
    const action = $("product-page-action");
    action.hidden = false;
    action.classList.toggle("soft-button", page === "requests" || page === "history");
    action.classList.toggle("primary-button", page !== "requests" && page !== "history");
    if (page === "users") {
      action.innerHTML = "Criar usuário <span>＋</span>";
      action.onclick = () => openModal("user");
    } else if (page === "requests") {
      action.innerHTML = "Aceitar o que couber";
      action.onclick = () => autoAccept();
    } else if (page === "history") {
      action.innerHTML = "Atualizar histórico";
      action.onclick = async () => {
        await refreshHistory();
        render();
        showToast("ok", "Histórico atualizado.");
      };
    } else {
      action.innerHTML = "Criar viagem <span>＋</span>";
      action.onclick = () => openModal("trip");
    }
  }

  function openModal(kind, value) {
    const modal = $("product-modal");
    const content = $("modal-content");
    modal.hidden = false;
    if (kind === "user") {
      content.innerHTML = `
        <span class="eyebrow">NOVA PESSOA</span><h2 id="modal-title">Criar usuário</h2>
        <p class="modal-subtitle">Adicione uma pessoa à simulação. Use um id entre <strong>1 e 32</strong>.</p>
        <form class="modal-form" data-modal-form="user">
          <label>Id do usuário (uu)<input name="uu" type="number" min="1" max="32" value="${nextId(state.users)}" required></label>
          <label class="check-inline"><input name="verify" type="checkbox" checked> Verificar perfil ao criar</label>
          <p class="modal-hint">Se o id já existir na fachada, a criação falha. Use “Reiniciar demonstração” ou escolha outro número.</p>
          <div class="modal-error" data-modal-error hidden></div>
          <button class="primary-button" type="submit">Cadastrar usuário</button>
        </form>`;
    } else if (kind === "trip") {
      content.innerHTML = `
        <span class="eyebrow">NOVA VIAGEM</span><h2 id="modal-title">Publicar uma viagem</h2>
        <p class="modal-subtitle">Monte um trajeto para que outras pessoas possam pedir carona.</p>
        <form class="modal-form" data-modal-form="trip">
          <div class="form-row"><label>Id da viagem (tt)<input name="tt" type="number" min="1" max="32" value="${nextId(state.trips)}" required></label><label>Motorista (dd)<input name="dd" type="number" min="1" max="32" value="${state.me}" required></label></div>
          <div class="form-row"><label>De (origem)<input name="oo" type="number" min="1" value="1" required></label><label>Para (destino)<input name="dest" type="number" min="1" value="2" required></label></div>
          <div class="form-row"><label>Assentos<input name="nn" type="number" min="1" value="2" required></label><label>Preço<input name="pp" type="number" min="0" value="10" required></label></div>
          <p class="modal-hint">O motorista precisa existir e estar verificado. Se falhar, verifique o usuário primeiro.</p>
          <div class="modal-error" data-modal-error hidden></div>
          <button class="primary-button" type="submit">Publicar viagem</button>
        </form>`;
    } else if (kind === "request") {
      content.innerHTML = `
        <span class="eyebrow">NOVA SOLICITAÇÃO</span><h2 id="modal-title">Pedir uma carona</h2>
        <p class="modal-subtitle">Você está pedindo uma vaga nesta viagem como <strong>usuário ${state.me}</strong>.</p>
        <form class="modal-form" data-modal-form="request">
          <input type="hidden" name="tt" value="${value}">
          <label>Id do pedido (rq)<input name="rq" type="number" min="1" max="64" value="${nextId(state.requests)}" required></label>
          <label>Quantos assentos?<input name="nn" type="number" min="1" value="1" required></label>
          <div class="modal-error" data-modal-error hidden></div>
          <button class="primary-button" type="submit">Enviar pedido</button>
        </form>`;
    } else if (kind === "score") {
      content.innerHTML = `
        <span class="eyebrow">AVALIAÇÃO</span><h2 id="modal-title">Dar uma nota</h2>
        <p class="modal-subtitle">A nota é uma operação da fachada, mostrada aqui de forma amigável.</p>
        <form class="modal-form" data-modal-form="score">
          <input type="hidden" name="uu" value="${value}">
          <label>Nota para usuário ${value}<select name="nn"><option value="5">5 — excelente</option><option value="4">4 — muito bom</option><option value="3">3 — bom</option><option value="2">2 — regular</option><option value="1">1 — ruim</option><option value="0">0 — não avaliar</option></select></label>
          <button class="primary-button" type="submit">Salvar nota</button>
        </form>`;
    } else if (kind === "switch") {
      content.innerHTML = `
        <span class="eyebrow">PERSPECTIVA</span><h2 id="modal-title">Quem está usando?</h2>
        <p class="modal-subtitle">Troque a perspectiva sem fingir que existe um login real.</p>
        <div class="switch-list">${[...state.users].sort((a, b) => a - b).map((uu) => `<button type="button" class="switch-user" data-switch-user="${uu}"><span class="avatar avatar-small">${uu}</span><span>Usuário ${uu}</span>${uu === state.me ? "<b>atual</b>" : ""}</button>`).join("") || empty("Crie um usuário primeiro.")}</div>`;
    } else if (kind === "trip-detail") {
      const tt = Number(value);
      const info = state.tripInfo[tt] || {};
      content.innerHTML = `
        <span class="eyebrow">DETALHE DA VIAGEM · <code>tt=${tt}</code></span><h2 id="modal-title">Sua próxima carona</h2>
        <div class="detail-route"><strong>${placeName(info.origin)} <span class="arrow">→</span> ${placeName(info.destination)}</strong><small>Motorista usuário ${info.driver ?? "—"} · ${info.seats ?? "—"} vagas disponíveis</small></div>
        <div class="trip-info-row"><span>Status</span><strong>${tripBadge(info.status)}</strong></div>
        <div class="trip-info-row"><span>Preço por pessoa</span><strong>R$ ${info.price ?? "—"}</strong></div>
        <div class="detail-actions">
          <button class="primary-button" type="button" data-detail-action="request" data-tt="${tt}">Pedir carona</button>
          <button class="soft-button" type="button" data-detail-action="start" data-tt="${tt}">Iniciar</button>
          <button class="soft-button" type="button" data-detail-action="finish" data-tt="${tt}">Concluir</button>
          <button class="soft-button" type="button" data-detail-action="cancel-trip" data-tt="${tt}">Cancelar viagem</button>
        </div>`;
    }
    bindModal();
  }

  function closeModal() {
    $("product-modal").hidden = true;
  }

  function bindModal() {
    const content = $("modal-content");
    content.querySelectorAll("[data-switch-user]").forEach((button) => {
      button.onclick = () => {
        state.me = Number(button.dataset.switchUser);
        closeModal();
        render();
        showToast("meta", `Agora você está vendo como usuário ${state.me}.`);
      };
    });
    const form = content.querySelector("[data-modal-form]");
    if (!form) return;
    form.onsubmit = async (event) => {
      event.preventDefault();
      const data = new FormData(form);
      const kind = form.dataset.modalForm;
      let result;
      const errorBox = form.querySelector("[data-modal-error]");
      const showFormError = (message) => {
        if (errorBox) {
          errorBox.hidden = false;
          errorBox.textContent = message;
        }
        showToast("fail", message);
      };
      const submitBtn = form.querySelector("button[type='submit']");
      if (submitBtn) submitBtn.disabled = true;
      try {
      if (kind === "user") {
        const uu = Number(data.get("uu"));
        const shouldVerify = data.get("verify") === "on";
        // UI burra: chama a máquina; a defensiva (ok/failed) fica na fachada.
        result = await callOp("register", [uu], `Usuário ${uu} cadastrado.`);
        if (result.report === "ok") {
          state.users.add(uu);
          state.me = uu;
          if (shouldVerify) {
            await callOp("verify_user", [uu], `Usuário ${uu} verificado.`);
          }
          await refreshUser(uu);
          closeModal();
          setPage("users");
          render();
          showToast("ok", shouldVerify ? `Usuário ${uu} criado e verificado.` : `Usuário ${uu} criado.`);
        } else {
          showFormError(`A fachada devolveu failed para register(${uu}). Tente outro id ou “Reiniciar demonstração”.`);
        }
      }
      if (kind === "trip") {
        const args = ["tt", "dd", "oo", "dest", "nn", "pp"].map((key) => Number(data.get(key)));
        result = await callOp("create_trip", args, `Viagem tt=${args[0]} publicada.`);
        if (result.report === "ok") {
          state.trips.add(args[0]);
          state.users.add(args[1]);
          await refreshTrip(args[0]);
          closeModal();
          setPage("trips");
          render();
          showToast("ok", "Viagem publicada.");
        } else {
          showFormError("A fachada devolveu failed para create_trip. A guarda defensiva da máquina recusou a chamada.");
        }
      }
      if (kind === "request") {
        const rq = Number(data.get("rq"));
        const tt = Number(data.get("tt"));
        const nn = Number(data.get("nn"));
        result = await callOp("request_ride", [rq, tt, state.me, nn], `Pedido rq=${rq} enviado.`);
        if (result.report === "ok") {
          state.requests.add(rq);
          state.requestMeta[rq] = { trip: tt, passenger: state.me, driver: state.tripInfo[tt]?.driver };
          await refreshRequest(rq);
          closeModal();
          setPage("requests");
          render();
          showToast("ok", "Pedido enviado ao motorista.");
        } else showToast("fail", "A fachada não aceitou este pedido.");
      }
      if (kind === "score") {
        const uu = Number(data.get("uu"));
        const nn = Number(data.get("nn"));
        result = await callOp("set_score", [uu, nn], `Nota de ${uu} atualizada.`);
        if (result.report === "ok") {
          await refreshUser(uu);
          closeModal();
          render();
          showToast("ok", "Nota salva.");
        } else showToast("fail", "Não foi possível salvar a nota.");
      }
      } finally {
        if (submitBtn) submitBtn.disabled = false;
      }
    };
  }

  async function tripAction(action, tt) {
    const operations = {
      start: ["start_trip", [tt, state.me], "Viagem iniciada."],
      finish: ["finish_trip", [tt, state.me], "Viagem concluída."],
      "cancel-trip": ["cancel_trip", [tt, state.me], "Viagem cancelada."],
    };
    const [op, args, message] = operations[action];
    const result = await callOp(op, args, message);
    if (result.report === "ok") showToast("ok", message);
    else showToast("fail", "A fachada recusou esta ação.");
    await refreshTrip(tt);
    await refreshHistory();
    render();
    openModal("trip-detail", tt);
  }

  async function requestAction(action, rq) {
    const operations = {
      accept: ["accept_request", [rq, state.me], "Pedido aceito."],
      refuse: ["refuse_request", [rq, state.me], "Pedido recusado."],
      cancel: ["cancel_request", [rq, state.me], "Pedido cancelado."],
      refresh: [null, null, "Pedido atualizado."],
    };
    const [op, args, message] = operations[action];
    const result = op ? await callOp(op, args, message) : { report: "ok" };
    if (op) showToast(result.report === "ok" ? "ok" : "fail", result.report === "ok" ? message : "A fachada recusou esta ação.");
    await refreshRequest(rq);
    const tt = state.requestMeta[rq]?.trip;
    if (tt != null) await refreshTrip(tt);
    render();
  }

  async function userAction(action, uu) {
    if (action === "switch") {
      state.me = Number(uu);
      render();
      showToast("meta", `Agora você está vendo como usuário ${uu}.`);
      return;
    }
    if (action === "score") {
      openModal("score", uu);
      return;
    }
    const result = await callOp("verify_user", [uu], `Usuário ${uu} verificado.`);
    showToast(result.report === "ok" ? "ok" : "fail", result.report === "ok" ? "Perfil verificado." : "A fachada recusou a verificação.");
    await refreshUser(uu);
    render();
  }

  async function autoAccept() {
    const result = await callOp("auto_accept_fitting", [], "Pedidos que cabem foram aceitos.");
    showToast(result.report === "ok" ? "ok" : "fail", result.report === "ok" ? "Pedidos compatíveis aceitos." : "A fachada recusou a operação.");
    await Promise.all([...state.requests].map(refreshRequest));
    await Promise.all([...state.trips].map(refreshTrip));
    render();
  }

  function bind() {
    document.querySelectorAll("[data-product-page]").forEach((button) => {
      button.onclick = () => setPage(button.dataset.productPage);
    });
    document.querySelectorAll("[data-product-page-link]").forEach((button) => {
      button.onclick = () => setPage(button.dataset.productPageLink);
    });
    document.querySelectorAll("[data-open-modal]").forEach((button) => {
      button.onclick = () => openModal(button.dataset.openModal);
    });
    document.querySelectorAll("[data-trip-filter]").forEach((button) => {
      button.onclick = () => {
        state.tripFilter = button.dataset.tripFilter;
        document.querySelectorAll("[data-trip-filter]").forEach((item) => item.classList.toggle("active", item === button));
        renderTrips();
      };
    });
    $("product-page-action").onclick = () => openModal("trip");
    $("product-refresh").onclick = refreshAll;
    $("product-change-me").onclick = () => openModal("switch");
    $("product-open-log").onclick = () => {
      $("product-activity-modal").hidden = false;
      renderActivity();
    };
    $("product-reset").onclick = async () => {
      await resetBackend(false);
      state.me = 1;
      await discoverEntities();
      setPage("home");
      render();
      showToast("ok", "Demonstração reiniciada. Agora você pode começar do zero.");
    };
    $("product-clear-activity").onclick = () => {
      state.activity = [];
      renderActivity();
    };
    document.querySelectorAll("[data-close-modal]").forEach((el) => { el.onclick = closeModal; });
    document.querySelectorAll("[data-close-activity]").forEach((el) => { el.onclick = () => { $("product-activity-modal").hidden = true; }; });

    $("users-grid").addEventListener("click", (event) => {
      const action = event.target.closest("[data-user-action]");
      if (action) userAction(action.dataset.userAction, Number(action.dataset.uu));
    });
    $("trips-grid").addEventListener("click", (event) => {
      const card = event.target.closest("[data-trip-detail]");
      if (card) openModal("trip-detail", Number(card.dataset.tripDetail));
    });
    $("requests-grid").addEventListener("click", (event) => {
      const action = event.target.closest("[data-request-action]");
      if (action) requestAction(action.dataset.requestAction, Number(action.dataset.rq));
    });
    $("modal-content").addEventListener("click", (event) => {
      const action = event.target.closest("[data-detail-action]");
      if (!action) return;
      const tt = Number(action.dataset.tt);
      if (action.dataset.detailAction === "request") openModal("request", tt);
      else tripAction(action.dataset.detailAction, tt);
    });
  }

  let initialized = false;
  async function initProductUi() {
    if (initialized) return;
    initialized = true;
    bind();
    setPage("home");
    render();
    showToast("meta", "Alinhando a fachada com a tela…");
    try {
      await resetBackend(false);
      state.me = 1;
      await discoverEntities();
      render();
      showToast("ok", "Pronto. Agora você pode criar o usuário 1.");
    } catch (error) {
      showToast("fail", "Não consegui reiniciar a fachada. Use “Reiniciar demonstração”.");
    }
  }

  document.addEventListener("DOMContentLoaded", initProductUi);
  initProductUi();
})();
