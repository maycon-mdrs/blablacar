/*
 * Interface burra — ajuste tipos/macros aos headers gerados pelo Atelier-B.
 * Ver c/README.md e o Main.c do RobustFifo da disciplina.
 */
#include <stdio.h>
#include "Blablacar.h"
#include "Users.h"
#include "Trips.h"
#include "Requests.h"
#include "History.h"

typedef Blablacar_ctx__REPORT report_t;

static void print_report(const char *op, report_t rr) {
    if (rr == Blablacar_ctx__ok) {
        printf("%s: ok\n", op);
    } else {
        printf("%s: failed\n", op);
    }
}

int main(void) {
    report_t rr = Blablacar_ctx__failed;
    Blablacar_ctx__TRIP_STATUS st;
    int seats_left = 0;
    int hist_len = 0;
    int trip_at = 0;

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
    printf("remaining_seats(1) = %d\n", seats_left);

    Blablacar__request_ride(1, 1, 2, 2, &rr);
    print_report("request_ride(1)", rr);

    Blablacar__accept_request(1, &rr);
    print_report("accept_request(1)", rr);

    Blablacar__get_trip_status(1, &st);
    printf("trip_status(1) = %d\n", (int)st);

    Blablacar__start_trip(1, &rr);
    print_report("start_trip(1)", rr);

    Blablacar__finish_trip(1, &rr);
    print_report("finish_trip(1)", rr);

    Blablacar__history_length(&hist_len);
    printf("history_length = %d\n", hist_len);
    if (hist_len >= 1) {
        Blablacar__history_at(1, &trip_at);
        printf("history_at(1) = %d\n", trip_at);
    }

    Blablacar__register(1, &rr);
    print_report("register(1) again", rr);

    printf("=== done ===\n");
    return 0;
}
