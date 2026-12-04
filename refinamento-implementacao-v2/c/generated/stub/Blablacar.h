#ifndef _Blablacar_h
#define _Blablacar_h

#include <stdint.h>
#include <stdbool.h>
#include "Blablacar_ctx.h"

#ifdef __cplusplus
extern "C" {
#endif

extern void Blablacar__INITIALISATION(void);

extern void Blablacar__register(int32_t uu, Blablacar_ctx__REPORT *rr);
extern void Blablacar__verify_user(int32_t uu, Blablacar_ctx__REPORT *rr);
extern void Blablacar__set_score(int32_t uu, int32_t nn, Blablacar_ctx__REPORT *rr);
extern void Blablacar__create_trip(int32_t tt, int32_t dd, int32_t oo, int32_t dest,
                                   int32_t nn, int32_t pp, Blablacar_ctx__REPORT *rr);
extern void Blablacar__request_ride(int32_t rq, int32_t tt, int32_t uu, int32_t nn,
                                    Blablacar_ctx__REPORT *rr);
extern void Blablacar__accept_request(int32_t rq, int32_t uu, Blablacar_ctx__REPORT *rr);
extern void Blablacar__refuse_request(int32_t rq, int32_t uu, Blablacar_ctx__REPORT *rr);
extern void Blablacar__auto_accept_fitting(Blablacar_ctx__REPORT *rr);
extern void Blablacar__cancel_request(int32_t rq, int32_t uu, Blablacar_ctx__REPORT *rr);
extern void Blablacar__cancel_trip(int32_t tt, int32_t uu, Blablacar_ctx__REPORT *rr);
extern void Blablacar__start_trip(int32_t tt, int32_t uu, Blablacar_ctx__REPORT *rr);
extern void Blablacar__finish_trip(int32_t tt, int32_t uu, Blablacar_ctx__REPORT *rr);

extern void Blablacar__remaining_seats(int32_t tt, int32_t *nn);
extern void Blablacar__user_exists(int32_t uu, bool *bb);
extern void Blablacar__trip_exists(int32_t tt, bool *bb);
extern void Blablacar__request_exists(int32_t rq, bool *bb);
extern void Blablacar__is_verified(int32_t uu, bool *bb);
extern void Blablacar__user_score(int32_t uu, int32_t *nn);
extern void Blablacar__get_trip_status(int32_t tt, Blablacar_ctx__TRIP_STATUS *st);
extern void Blablacar__get_req_status(int32_t rq, Blablacar_ctx__REQ_STATUS *st);
extern void Blablacar__get_req_seats(int32_t rq, int32_t *nn);
extern void Blablacar__is_accepted_on(int32_t tt, int32_t uu, bool *bb);
extern void Blablacar__get_driver(int32_t tt, int32_t *dd);
extern void Blablacar__get_origin(int32_t tt, int32_t *oo);
extern void Blablacar__get_destination(int32_t tt, int32_t *de);
extern void Blablacar__get_price(int32_t tt, int32_t *pp);
extern void Blablacar__history_length(int32_t *nn);
extern void Blablacar__history_at(int32_t ii, int32_t *tt);
extern void Blablacar__history_position(int32_t tt, int32_t *nn);

#ifdef __cplusplus
}
#endif

#endif
