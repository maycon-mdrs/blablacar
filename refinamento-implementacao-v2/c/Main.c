/*
 * Interface burra (manual) — só fala com a fachada Blablacar.h.
 * Não incluir Users.h / Trips.h / Requests.h / History.h (evita burlar Blablacar_i).
 *
 * Uso:
 *   blablacar_cli --demo
 *   blablacar_cli --cli          # JSON lines em stdin (estado persistente no processo)
 *   blablacar_cli --reset        # reinicializa (só com --cli sob o mesmo processo via comando)
 *
 * Linha CLI (exemplo):
 *   {"op":"register","args":[1]}
 * Resposta:
 *   {"report":"ok"}
 *   {"report":"ok","out":2}
 *   {"report":"failed","error":"..."}
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include "Blablacar.h"

typedef Blablacar_ctx__REPORT report_t;

static const char *report_str(report_t rr) {
    return (rr == Blablacar_ctx__ok) ? "ok" : "failed";
}

static void print_report(const char *op, report_t rr) {
    printf("%s: %s\n", op, report_str(rr));
}

static void run_demo(void) {
    report_t rr = Blablacar_ctx__failed;
    Blablacar_ctx__TRIP_STATUS st;
    int32_t seats_left = 0;
    int32_t hist_len = 0;
    int32_t trip_at = 0;

    printf("=== BlaBlaCar demo v2 ===\n");
    Blablacar__INITIALISATION();

    Blablacar__register(1, &rr);
    print_report("register(1)", rr);
    Blablacar__register(2, &rr);
    print_report("register(2)", rr);

    Blablacar__verify_user(1, &rr);
    print_report("verify_user(1)", rr);
    Blablacar__verify_user(2, &rr);
    print_report("verify_user(2)", rr);

    Blablacar__create_trip(1, 1, 1, 2, 2, 10, &rr);
    print_report("create_trip(1)", rr);

    Blablacar__remaining_seats(1, &seats_left);
    printf("remaining_seats(1) = %d\n", (int)seats_left);

    Blablacar__request_ride(1, 1, 2, 2, &rr);
    print_report("request_ride(1)", rr);

    Blablacar__accept_request(1, 1, &rr);
    print_report("accept_request(1,1)", rr);

    Blablacar__get_trip_status(1, &st);
    printf("trip_status(1) = %d\n", (int)st);

    Blablacar__start_trip(1, 1, &rr);
    print_report("start_trip(1,1)", rr);

    Blablacar__finish_trip(1, 1, &rr);
    print_report("finish_trip(1,1)", rr);

    Blablacar__history_length(&hist_len);
    printf("history_length = %d\n", (int)hist_len);
    if (hist_len >= 1) {
        Blablacar__history_at(1, &trip_at);
        printf("history_at(1) = %d\n", (int)trip_at);
    }

    Blablacar__register(1, &rr);
    print_report("register(1) again", rr);

    printf("=== done ===\n");
}

/* Parser JSON mínimo: {"op":"name","args":[1,2,...]} — sem strings nos args. */
static int parse_op_line(const char *line, char *op, int32_t *args, int max_args, int *nargs) {
    const char *p;
    const char *q;
    int i = 0;
    *nargs = 0;
    op[0] = '\0';

    p = strstr(line, "\"op\"");
    if (!p) return 0;
    p = strchr(p, ':');
    if (!p) return 0;
    p = strchr(p, '"');
    if (!p) return 0;
    p++;
    q = strchr(p, '"');
    if (!q || (size_t)(q - p) >= 64) return 0;
    memcpy(op, p, (size_t)(q - p));
    op[q - p] = '\0';

    p = strstr(line, "\"args\"");
    if (!p) return 1;
    p = strchr(p, '[');
    if (!p) return 1;
    p++;
    while (*p && *p != ']' && i < max_args) {
        while (*p && (isspace((unsigned char)*p) || *p == ',')) p++;
        if (*p == ']' || !*p) break;
        args[i++] = (int32_t)strtol(p, (char **)&p, 10);
    }
    *nargs = i;
    return 1;
}

static void emit_ok(void) { printf("{\"report\":\"ok\"}\n"); fflush(stdout); }
static void emit_failed(void) { printf("{\"report\":\"failed\"}\n"); fflush(stdout); }
static void emit_out_i(int32_t v) {
    printf("{\"report\":\"ok\",\"out\":%d}\n", (int)v);
    fflush(stdout);
}
static void emit_out_b(bool v) {
    printf("{\"report\":\"ok\",\"out\":%s}\n", v ? "true" : "false");
    fflush(stdout);
}
static void emit_err(const char *msg) {
    printf("{\"report\":\"failed\",\"error\":\"%s\"}\n", msg);
    fflush(stdout);
}

static void dispatch(const char *op, int32_t *a, int n) {
    report_t rr = Blablacar_ctx__failed;
    Blablacar_ctx__TRIP_STATUS tst;
    Blablacar_ctx__REQ_STATUS rst;
    int32_t out = 0;
    bool bb = false;

    if (strcmp(op, "reset") == 0 || strcmp(op, "INITIALISATION") == 0) {
        Blablacar__INITIALISATION();
        emit_ok();
        return;
    }

#define NEED(k) do { if (n < (k)) { emit_err("arity"); return; } } while (0)

    if (strcmp(op, "register") == 0) { NEED(1); Blablacar__register(a[0], &rr); }
    else if (strcmp(op, "verify_user") == 0) { NEED(1); Blablacar__verify_user(a[0], &rr); }
    else if (strcmp(op, "set_score") == 0) { NEED(2); Blablacar__set_score(a[0], a[1], &rr); }
    else if (strcmp(op, "create_trip") == 0) {
        NEED(6); Blablacar__create_trip(a[0], a[1], a[2], a[3], a[4], a[5], &rr);
    } else if (strcmp(op, "request_ride") == 0) {
        NEED(4); Blablacar__request_ride(a[0], a[1], a[2], a[3], &rr);
    } else if (strcmp(op, "accept_request") == 0) { NEED(2); Blablacar__accept_request(a[0], a[1], &rr); }
    else if (strcmp(op, "refuse_request") == 0) { NEED(2); Blablacar__refuse_request(a[0], a[1], &rr); }
    else if (strcmp(op, "auto_accept_fitting") == 0) { Blablacar__auto_accept_fitting(&rr); }
    else if (strcmp(op, "cancel_request") == 0) { NEED(2); Blablacar__cancel_request(a[0], a[1], &rr); }
    else if (strcmp(op, "cancel_trip") == 0) { NEED(2); Blablacar__cancel_trip(a[0], a[1], &rr); }
    else if (strcmp(op, "start_trip") == 0) { NEED(2); Blablacar__start_trip(a[0], a[1], &rr); }
    else if (strcmp(op, "finish_trip") == 0) { NEED(2); Blablacar__finish_trip(a[0], a[1], &rr); }
    else if (strcmp(op, "remaining_seats") == 0) {
        NEED(1); Blablacar__remaining_seats(a[0], &out); emit_out_i(out); return;
    } else if (strcmp(op, "user_exists") == 0) {
        NEED(1); Blablacar__user_exists(a[0], &bb); emit_out_b(bb); return;
    } else if (strcmp(op, "trip_exists") == 0) {
        NEED(1); Blablacar__trip_exists(a[0], &bb); emit_out_b(bb); return;
    } else if (strcmp(op, "request_exists") == 0) {
        NEED(1); Blablacar__request_exists(a[0], &bb); emit_out_b(bb); return;
    } else if (strcmp(op, "is_verified") == 0) {
        NEED(1); Blablacar__is_verified(a[0], &bb); emit_out_b(bb); return;
    } else if (strcmp(op, "user_score") == 0) {
        NEED(1); Blablacar__user_score(a[0], &out); emit_out_i(out); return;
    } else if (strcmp(op, "get_trip_status") == 0) {
        NEED(1); Blablacar__get_trip_status(a[0], &tst); emit_out_i((int32_t)tst); return;
    } else if (strcmp(op, "get_req_status") == 0) {
        NEED(1); Blablacar__get_req_status(a[0], &rst); emit_out_i((int32_t)rst); return;
    } else if (strcmp(op, "get_req_seats") == 0) {
        NEED(1); Blablacar__get_req_seats(a[0], &out); emit_out_i(out); return;
    } else if (strcmp(op, "is_accepted_on") == 0) {
        NEED(2); Blablacar__is_accepted_on(a[0], a[1], &bb); emit_out_b(bb); return;
    } else if (strcmp(op, "get_driver") == 0) {
        NEED(1); Blablacar__get_driver(a[0], &out); emit_out_i(out); return;
    } else if (strcmp(op, "get_origin") == 0) {
        NEED(1); Blablacar__get_origin(a[0], &out); emit_out_i(out); return;
    } else if (strcmp(op, "get_destination") == 0) {
        NEED(1); Blablacar__get_destination(a[0], &out); emit_out_i(out); return;
    } else if (strcmp(op, "get_price") == 0) {
        NEED(1); Blablacar__get_price(a[0], &out); emit_out_i(out); return;
    } else if (strcmp(op, "history_length") == 0) {
        Blablacar__history_length(&out); emit_out_i(out); return;
    } else if (strcmp(op, "history_at") == 0) {
        NEED(1); Blablacar__history_at(a[0], &out); emit_out_i(out); return;
    } else if (strcmp(op, "history_position") == 0) {
        NEED(1); Blablacar__history_position(a[0], &out); emit_out_i(out); return;
    } else {
        emit_err("unknown_op");
        return;
    }

    if (rr == Blablacar_ctx__ok) emit_ok();
    else emit_failed();
#undef NEED
}

static void run_cli(void) {
    char line[512];
    char op[64];
    int32_t args[8];
    int nargs;

    /* Evita buffer cheio em pipe (ponte HTTP). */
    setvbuf(stdout, NULL, _IONBF, 0);
    setvbuf(stdin, NULL, _IONBF, 0);

    Blablacar__INITIALISATION();
    fprintf(stderr, "blablacar_cli ready (JSON lines). Ctrl+C / EOF to exit.\n");

    while (fgets(line, sizeof line, stdin)) {
        if (line[0] == '\n' || line[0] == '\r' || line[0] == '#') continue;
        if (!parse_op_line(line, op, args, 8, &nargs)) {
            emit_err("bad_json");
            continue;
        }
        dispatch(op, args, nargs);
    }
}

int main(int argc, char **argv) {
    if (argc >= 2 && strcmp(argv[1], "--cli") == 0) {
        run_cli();
        return 0;
    }
    /* default: demo (também aceita --demo) */
    run_demo();
    return 0;
}
