#ifndef _Blablacar_ctx_h
#define _Blablacar_ctx_h

#ifdef __cplusplus
extern "C" {
#endif

typedef enum {
    Blablacar_ctx__open = 0,
    Blablacar_ctx__full = 1,
    Blablacar_ctx__ongoing = 2,
    Blablacar_ctx__finished = 3,
    Blablacar_ctx__cancelled = 4
} Blablacar_ctx__TRIP_STATUS;

typedef enum {
    Blablacar_ctx__pending = 0,
    Blablacar_ctx__accepted = 1,
    Blablacar_ctx__refused = 2,
    Blablacar_ctx__cancelled_req = 3
} Blablacar_ctx__REQ_STATUS;

typedef enum {
    Blablacar_ctx__ok = 0,
    Blablacar_ctx__failed = 1
} Blablacar_ctx__REPORT;

#define Blablacar_ctx__max_seats 8
#define Blablacar_ctx__min_score 0
#define Blablacar_ctx__max_hist 50

#ifdef __cplusplus
}
#endif

#endif
