/*
 * STUB de desenvolvimento — NÃO é o C do Atelier-B.
 * Substitua por Blablacar_i.c (+ módulos) gerados na pasta generated/.
 */
#include "Blablacar.h"
#include <string.h>

#define MAX_U 32
#define MAX_T 32
#define MAX_R 64
#define MAX_H Blablacar_ctx__max_hist

static int u_exists[MAX_U + 1];
static int u_verified[MAX_U + 1];
static int u_score[MAX_U + 1];

static int t_exists[MAX_T + 1];
static int t_driver[MAX_T + 1];
static int t_origin[MAX_T + 1];
static int t_dest[MAX_T + 1];
static int t_seats[MAX_T + 1];
static int t_price[MAX_T + 1];
static Blablacar_ctx__TRIP_STATUS t_status[MAX_T + 1];
static int t_occ[MAX_T + 1];

static int r_exists[MAX_R + 1];
static int r_trip[MAX_R + 1];
static int r_pass[MAX_R + 1];
static int r_seats[MAX_R + 1];
static Blablacar_ctx__REQ_STATUS r_status[MAX_R + 1];

static int h_len;
static int h_arr[MAX_H + 1];

static int valid_u(int uu) { return uu >= 1 && uu <= MAX_U; }
static int valid_t(int tt) { return tt >= 1 && tt <= MAX_T; }
static int valid_r(int rq) { return rq >= 1 && rq <= MAX_R; }

void Blablacar__INITIALISATION(void) {
    memset(u_exists, 0, sizeof u_exists);
    memset(u_verified, 0, sizeof u_verified);
    memset(u_score, 0, sizeof u_score);
    memset(t_exists, 0, sizeof t_exists);
    memset(r_exists, 0, sizeof r_exists);
    h_len = 0;
}

void Blablacar__register(int32_t uu, Blablacar_ctx__REPORT *rr) {
    if (!valid_u(uu) || u_exists[uu]) { *rr = Blablacar_ctx__failed; return; }
    u_exists[uu] = 1;
    u_verified[uu] = 0;
    u_score[uu] = 0;
    *rr = Blablacar_ctx__ok;
}

void Blablacar__verify_user(int32_t uu, Blablacar_ctx__REPORT *rr) {
    if (!valid_u(uu) || !u_exists[uu] || u_verified[uu]) {
        *rr = Blablacar_ctx__failed; return;
    }
    u_verified[uu] = 1;
    *rr = Blablacar_ctx__ok;
}

void Blablacar__set_score(int32_t uu, int32_t nn, Blablacar_ctx__REPORT *rr) {
    if (!valid_u(uu) || !u_exists[uu] || nn < 0 || nn > 5) {
        *rr = Blablacar_ctx__failed; return;
    }
    u_score[uu] = nn;
    *rr = Blablacar_ctx__ok;
}

void Blablacar__create_trip(int32_t tt, int32_t dd, int32_t oo, int32_t dest,
                            int32_t nn, int32_t pp, Blablacar_ctx__REPORT *rr) {
    if (!valid_t(tt) || t_exists[tt] || !valid_u(dd) || !u_exists[dd] ||
        !u_verified[dd] || oo == dest || nn < 1 || nn > Blablacar_ctx__max_seats || pp < 0) {
        *rr = Blablacar_ctx__failed; return;
    }
    t_exists[tt] = 1;
    t_driver[tt] = dd;
    t_origin[tt] = oo;
    t_dest[tt] = dest;
    t_seats[tt] = nn;
    t_price[tt] = pp;
    t_status[tt] = Blablacar_ctx__open;
    t_occ[tt] = 0;
    *rr = Blablacar_ctx__ok;
}

void Blablacar__request_ride(int32_t rq, int32_t tt, int32_t uu, int32_t nn,
                             Blablacar_ctx__REPORT *rr) {
    int i;
    if (!valid_r(rq) || r_exists[rq] || !valid_t(tt) || !t_exists[tt] ||
        t_status[tt] != Blablacar_ctx__open || !valid_u(uu) || !u_exists[uu] ||
        !u_verified[uu] || u_score[uu] < Blablacar_ctx__min_score ||
        uu == t_driver[tt] || nn < 1 || nn > Blablacar_ctx__max_seats ||
        nn > t_seats[tt] || t_occ[tt] >= t_seats[tt]) {
        *rr = Blablacar_ctx__failed; return;
    }
    for (i = 1; i <= MAX_R; i++) {
        if (r_exists[i] && r_trip[i] == tt && r_pass[i] == uu &&
            (r_status[i] == Blablacar_ctx__pending || r_status[i] == Blablacar_ctx__accepted)) {
            *rr = Blablacar_ctx__failed; return;
        }
    }
    r_exists[rq] = 1;
    r_trip[rq] = tt;
    r_pass[rq] = uu;
    r_seats[rq] = nn;
    r_status[rq] = Blablacar_ctx__pending;
    *rr = Blablacar_ctx__ok;
}

void Blablacar__accept_request(int32_t rq, int32_t uu, Blablacar_ctx__REPORT *rr) {
    int tt, i;
    if (!valid_r(rq) || !r_exists[rq] || r_status[rq] != Blablacar_ctx__pending) {
        *rr = Blablacar_ctx__failed; return;
    }
    tt = r_trip[rq];
    if (!t_exists[tt] || !valid_u(uu) || !u_exists[uu] || uu != t_driver[tt] ||
        t_status[tt] != Blablacar_ctx__open ||
        t_occ[tt] + r_seats[rq] > t_seats[tt]) {
        *rr = Blablacar_ctx__failed; return;
    }
    t_occ[tt] += r_seats[rq];
    r_status[rq] = Blablacar_ctx__accepted;
    if (t_occ[tt] == t_seats[tt]) {
        t_status[tt] = Blablacar_ctx__full;
        for (i = 1; i <= MAX_R; i++) {
            if (r_exists[i] && r_trip[i] == tt && r_status[i] == Blablacar_ctx__pending)
                r_status[i] = Blablacar_ctx__refused;
        }
    }
    *rr = Blablacar_ctx__ok;
}

void Blablacar__refuse_request(int32_t rq, int32_t uu, Blablacar_ctx__REPORT *rr) {
    int tt;
    if (!valid_r(rq) || !r_exists[rq] || r_status[rq] != Blablacar_ctx__pending) {
        *rr = Blablacar_ctx__failed; return;
    }
    tt = r_trip[rq];
    if (!t_exists[tt] || !valid_u(uu) || !u_exists[uu] || uu != t_driver[tt]) {
        *rr = Blablacar_ctx__failed; return;
    }
    r_status[rq] = Blablacar_ctx__refused;
    *rr = Blablacar_ctx__ok;
}

void Blablacar__auto_accept_fitting(Blablacar_ctx__REPORT *rr) {
    int i;
    for (i = 1; i <= MAX_R; i++) {
        if (r_exists[i] && r_status[i] == Blablacar_ctx__pending) {
            int tt = r_trip[i];
            if (t_exists[tt] && t_status[tt] == Blablacar_ctx__open &&
                t_occ[tt] + r_seats[i] <= t_seats[tt]) {
                Blablacar__accept_request(i, t_driver[tt], rr);
                return;
            }
        }
    }
    *rr = Blablacar_ctx__failed;
}

void Blablacar__cancel_request(int32_t rq, int32_t uu, Blablacar_ctx__REPORT *rr) {
    int tt;
    if (!valid_r(rq) || !r_exists[rq]) { *rr = Blablacar_ctx__failed; return; }
    if (!valid_u(uu) || !u_exists[uu] || uu != r_pass[rq]) {
        *rr = Blablacar_ctx__failed; return;
    }
    if (r_status[rq] != Blablacar_ctx__pending && r_status[rq] != Blablacar_ctx__accepted) {
        *rr = Blablacar_ctx__failed; return;
    }
    tt = r_trip[rq];
    if (!t_exists[tt] ||
        (t_status[tt] != Blablacar_ctx__open && t_status[tt] != Blablacar_ctx__full)) {
        *rr = Blablacar_ctx__failed; return;
    }
    if (r_status[rq] == Blablacar_ctx__accepted) {
        t_occ[tt] -= r_seats[rq];
        t_status[tt] = Blablacar_ctx__open;
    }
    r_status[rq] = Blablacar_ctx__cancelled_req;
    *rr = Blablacar_ctx__ok;
}

void Blablacar__cancel_trip(int32_t tt, int32_t uu, Blablacar_ctx__REPORT *rr) {
    int i;
    if (!valid_t(tt) || !t_exists[tt] ||
        !valid_u(uu) || !u_exists[uu] || uu != t_driver[tt] ||
        (t_status[tt] != Blablacar_ctx__open && t_status[tt] != Blablacar_ctx__full)) {
        *rr = Blablacar_ctx__failed; return;
    }
    for (i = 1; i <= MAX_R; i++) {
        if (r_exists[i] && r_trip[i] == tt &&
            (r_status[i] == Blablacar_ctx__pending || r_status[i] == Blablacar_ctx__accepted))
            r_status[i] = Blablacar_ctx__cancelled_req;
    }
    t_status[tt] = Blablacar_ctx__cancelled;
    t_occ[tt] = 0;
    *rr = Blablacar_ctx__ok;
}

void Blablacar__start_trip(int32_t tt, int32_t uu, Blablacar_ctx__REPORT *rr) {
    int i;
    if (!valid_t(tt) || !t_exists[tt] ||
        !valid_u(uu) || !u_exists[uu] || uu != t_driver[tt] ||
        (t_status[tt] != Blablacar_ctx__open && t_status[tt] != Blablacar_ctx__full) ||
        t_occ[tt] < 1) {
        *rr = Blablacar_ctx__failed; return;
    }
    for (i = 1; i <= MAX_R; i++) {
        if (r_exists[i] && r_trip[i] == tt && r_status[i] == Blablacar_ctx__pending)
            r_status[i] = Blablacar_ctx__refused;
    }
    t_status[tt] = Blablacar_ctx__ongoing;
    *rr = Blablacar_ctx__ok;
}

void Blablacar__finish_trip(int32_t tt, int32_t uu, Blablacar_ctx__REPORT *rr) {
    if (!valid_t(tt) || !t_exists[tt] ||
        !valid_u(uu) || !u_exists[uu] || uu != t_driver[tt] ||
        t_status[tt] != Blablacar_ctx__ongoing ||
        h_len >= Blablacar_ctx__max_hist) {
        *rr = Blablacar_ctx__failed; return;
    }
    t_status[tt] = Blablacar_ctx__finished;
    h_len += 1;
    h_arr[h_len] = tt;
    *rr = Blablacar_ctx__ok;
}

void Blablacar__remaining_seats(int32_t tt, int32_t *nn) {
    *nn = (valid_t(tt) && t_exists[tt]) ? (t_seats[tt] - t_occ[tt]) : 0;
}

void Blablacar__user_exists(int32_t uu, bool *bb) {
    *bb = (valid_u(uu) && u_exists[uu]) ? true : false;
}

void Blablacar__trip_exists(int32_t tt, bool *bb) {
    *bb = (valid_t(tt) && t_exists[tt]) ? true : false;
}

void Blablacar__request_exists(int32_t rq, bool *bb) {
    *bb = (valid_r(rq) && r_exists[rq]) ? true : false;
}

void Blablacar__is_verified(int32_t uu, bool *bb) {
    *bb = (valid_u(uu) && u_exists[uu] && u_verified[uu]) ? true : false;
}

void Blablacar__user_score(int32_t uu, int32_t *nn) {
    *nn = (valid_u(uu) && u_exists[uu]) ? u_score[uu] : 0;
}

void Blablacar__get_trip_status(int32_t tt, Blablacar_ctx__TRIP_STATUS *st) {
    *st = (valid_t(tt) && t_exists[tt]) ? t_status[tt] : Blablacar_ctx__cancelled;
}

void Blablacar__get_req_status(int32_t rq, Blablacar_ctx__REQ_STATUS *st) {
    *st = (valid_r(rq) && r_exists[rq]) ? r_status[rq] : Blablacar_ctx__refused;
}

void Blablacar__get_req_seats(int32_t rq, int32_t *nn) {
    *nn = (valid_r(rq) && r_exists[rq]) ? r_seats[rq] : 0;
}

void Blablacar__is_accepted_on(int32_t tt, int32_t uu, bool *bb) {
    int i;
    *bb = false;
    for (i = 1; i <= MAX_R; i++) {
        if (r_exists[i] && r_trip[i] == tt && r_pass[i] == uu &&
            r_status[i] == Blablacar_ctx__accepted) {
            *bb = true; return;
        }
    }
}

void Blablacar__get_driver(int32_t tt, int32_t *dd) {
    *dd = (valid_t(tt) && t_exists[tt]) ? t_driver[tt] : 0;
}

void Blablacar__get_origin(int32_t tt, int32_t *oo) {
    *oo = (valid_t(tt) && t_exists[tt]) ? t_origin[tt] : 0;
}

void Blablacar__get_destination(int32_t tt, int32_t *de) {
    *de = (valid_t(tt) && t_exists[tt]) ? t_dest[tt] : 0;
}

void Blablacar__get_price(int32_t tt, int32_t *pp) {
    *pp = (valid_t(tt) && t_exists[tt]) ? t_price[tt] : 0;
}

void Blablacar__history_length(int32_t *nn) { *nn = h_len; }

void Blablacar__history_at(int32_t ii, int32_t *tt) {
    *tt = (ii >= 1 && ii <= h_len) ? h_arr[ii] : 0;
}

void Blablacar__history_position(int32_t tt, int32_t *nn) {
    int i;
    *nn = 0;
    for (i = 1; i <= h_len; i++) {
        if (h_arr[i] == tt) { *nn = i; return; }
    }
}
