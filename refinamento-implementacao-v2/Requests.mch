MACHINE Requests
SEES
  Blablacar_ctx
VARIABLES
  r_requests,
  r_trip,
  r_passenger,
  r_seats,
  r_status
INVARIANT
  r_requests <: REQUESTS &
  r_trip : r_requests --> TRIPS &
  r_passenger : r_requests --> USERS &
  r_seats : r_requests --> 1..max_seats &
  r_status : r_requests --> REQ_STATUS
INITIALISATION
  r_requests := {} ||
  r_trip := {} ||
  r_passenger := {} ||
  r_seats := {} ||
  r_status := {}
OPERATIONS
  rr <-- create_request(rq, tt, uu, nn) =
    PRE
      rq : REQUESTS &
      tt : TRIPS &
      uu : USERS &
      nn : NAT
    THEN
      IF rq /: r_requests &
         nn : 1..max_seats
      THEN
        rr := ok ||
        r_requests := r_requests \/ {rq} ||
        r_trip := r_trip <+ {rq |-> tt} ||
        r_passenger := r_passenger <+ {rq |-> uu} ||
        r_seats := r_seats <+ {rq |-> nn} ||
        r_status := r_status <+ {rq |-> pending}
      ELSE
        rr := failed
      END
    END;

  rr <-- set_accepted(rq) =
    PRE
      rq : REQUESTS
    THEN
      IF rq : r_requests & r_status(rq) = pending THEN
        rr := ok ||
        r_status := r_status <+ {rq |-> accepted}
      ELSE
        rr := failed
      END
    END;

  rr <-- set_refused(rq) =
    PRE
      rq : REQUESTS
    THEN
      IF rq : r_requests & r_status(rq) = pending THEN
        rr := ok ||
        r_status := r_status <+ {rq |-> refused}
      ELSE
        rr := failed
      END
    END;

  rr <-- set_cancelled(rq) =
    PRE
      rq : REQUESTS
    THEN
      IF rq : r_requests & r_status(rq) : {pending, accepted} THEN
        rr := ok ||
        r_status := r_status <+ {rq |-> cancelled_req}
      ELSE
        rr := failed
      END
    END;

  rr <-- refuse_pending_of_trip(tt) =
    PRE
      tt : TRIPS
    THEN
      LET pendings BE
        pendings = r_trip~[{tt}] /\ r_status~[{pending}]
      IN
        rr := ok ||
        r_status := r_status <+ (pendings * {refused})
      END
    END;

  rr <-- cancel_active_of_trip(tt) =
    PRE
      tt : TRIPS
    THEN
      LET active BE
        active = r_trip~[{tt}] /\ r_status~[{pending, accepted}]
      IN
        rr := ok ||
        r_status := r_status <+ (active * {cancelled_req})
      END
    END;

  st <-- r_get_req_status(rq) =
    PRE
      rq : REQUESTS &
      rq : r_requests
    THEN
      st := r_status(rq)
    END;

  nn <-- r_get_req_seats(rq) =
    PRE
      rq : REQUESTS &
      rq : r_requests
    THEN
      nn := r_seats(rq)
    END;

  tt <-- get_req_trip(rq) =
    PRE
      rq : REQUESTS &
      rq : r_requests
    THEN
      tt := r_trip(rq)
    END;

  uu <-- get_req_passenger(rq) =
    PRE
      rq : REQUESTS &
      rq : r_requests
    THEN
      uu := r_passenger(rq)
    END;

  bb <-- r_request_exists(rq) =
    PRE
      rq : REQUESTS
    THEN
      IF rq : r_requests THEN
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
      IF #rq.(rq : r_requests &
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
      IF #rq.(rq : r_requests &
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
      #rx.(rx : r_requests & r_status(rx) = pending)
    THEN
      rq := min(r_status~[{pending}])
    END
END
