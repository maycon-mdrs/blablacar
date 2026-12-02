MACHINE Requests
SEES
  Blablacar_ctx
VARIABLES
  r_set,
  r_trip,
  r_passenger,
  r_seats,
  r_status
INVARIANT
  r_set <: REQUESTS &
  r_trip : r_set --> TRIPS &
  r_passenger : r_set --> USERS &
  r_seats : r_set --> 1..max_seats &
  r_status : r_set --> REQ_STATUS
INITIALISATION
  r_set := {} ||
  r_trip := {} ||
  r_passenger := {} ||
  r_seats := {} ||
  r_status := {}
OPERATIONS
  rr <-- create_request(rq, tt, uu, nn) =
    IF rq : REQUESTS &
       rq /: r_set &
       tt : TRIPS &
       uu : USERS &
       nn : 1..max_seats
    THEN
      rr := ok ||
      r_set := r_set \/ {rq} ||
      r_trip := r_trip <+ {rq |-> tt} ||
      r_passenger := r_passenger <+ {rq |-> uu} ||
      r_seats := r_seats <+ {rq |-> nn} ||
      r_status := r_status <+ {rq |-> pending}
    ELSE
      rr := failed
    END;

  rr <-- set_accepted(rq) =
    IF rq : r_set & r_status(rq) = pending THEN
      rr := ok ||
      r_status := r_status <+ {rq |-> accepted}
    ELSE
      rr := failed
    END;

  rr <-- set_refused(rq) =
    IF rq : r_set & r_status(rq) = pending THEN
      rr := ok ||
      r_status := r_status <+ {rq |-> refused}
    ELSE
      rr := failed
    END;

  rr <-- set_cancelled(rq) =
    IF rq : r_set & r_status(rq) : {pending, accepted} THEN
      rr := ok ||
      r_status := r_status <+ {rq |-> cancelled_req}
    ELSE
      rr := failed
    END;

  rr <-- refuse_pending_of_trip(tt) =
    IF tt : TRIPS THEN
      LET pendings BE
        pendings = r_trip~[{tt}] /\ r_status~[{pending}]
      IN
        rr := ok ||
        r_status := r_status <+ (pendings * {refused})
      END
    ELSE
      rr := failed
    END;

  rr <-- cancel_active_of_trip(tt) =
    IF tt : TRIPS THEN
      LET active BE
        active = r_trip~[{tt}] /\ r_status~[{pending, accepted}]
      IN
        rr := ok ||
        r_status := r_status <+ (active * {cancelled_req})
      END
    ELSE
      rr := failed
    END;

  st <-- r_get_req_status(rq) =
    PRE
      rq : r_set
    THEN
      st := r_status(rq)
    END;

  nn <-- r_get_req_seats(rq) =
    PRE
      rq : r_set
    THEN
      nn := r_seats(rq)
    END;

  tt <-- get_req_trip(rq) =
    PRE
      rq : r_set
    THEN
      tt := r_trip(rq)
    END;

  uu <-- get_req_passenger(rq) =
    PRE
      rq : r_set
    THEN
      uu := r_passenger(rq)
    END;

  bb <-- request_exists(rq) =
    PRE
      rq : REQUESTS
    THEN
      IF rq : r_set THEN
        bb := TRUE
      ELSE
        bb := FALSE
      END
    END;

  bb <-- has_active_on(tt, uu) =
    PRE
      tt : TRIPS &
      uu : USERS
    THEN
      IF #rq.(rq : r_set &
              r_trip(rq) = tt &
              r_passenger(rq) = uu &
              r_status(rq) : {pending, accepted})
      THEN
        bb := TRUE
      ELSE
        bb := FALSE
      END
    END;

  bb <-- r_is_accepted_on(tt, uu) =
    PRE
      tt : TRIPS &
      uu : USERS
    THEN
      IF #rq.(rq : r_set &
              r_trip(rq) = tt &
              r_passenger(rq) = uu &
              r_status(rq) = accepted)
      THEN
        bb := TRUE
      ELSE
        bb := FALSE
      END
    END;

  rq <-- min_fitting_pending =
    PRE
      #r.(r : r_set & r_status(r) = pending)
    THEN
      rq := min(r_status~[{pending}])
    END
END
