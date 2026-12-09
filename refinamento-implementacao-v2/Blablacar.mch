MACHINE Blablacar
SEES
  Blablacar_ctx
VARIABLES
  users,
  verified,
  score,
  trips,
  driver,
  origin,
  destination,
  seats,
  price,
  trip_status,
  occupation,
  requests,
  req_trip,
  req_passenger,
  req_seats,
  req_status,
  history_len,
  hist
INVARIANT
  users <: USERS &
  verified : users --> BOOL &
  score : users --> 0..5 &
  trips <: TRIPS &
  driver : trips --> USERS &
  ran(driver) <: users &
  origin : trips --> LOCATIONS &
  destination : trips --> LOCATIONS &
  seats : trips --> 1..max_seats &
  price : trips --> NAT &
  trip_status : trips --> TRIP_STATUS &
  occupation : trips --> 0..max_seats &
  requests <: REQUESTS &
  req_trip : requests --> TRIPS &
  ran(req_trip) <: trips &
  req_passenger : requests --> USERS &
  ran(req_passenger) <: users &
  req_seats : requests --> 1..max_seats &
  req_status : requests --> REQ_STATUS &
  history_len : 0..max_hist &
  hist : 1..history_len >-> TRIPS &
  ran(hist) <: trips &
  !tt.(tt : trips => origin(tt) /= destination(tt)) &
  !rr.(rr : requests => req_passenger(rr) /= driver(req_trip(rr))) &
  !rr.(rr : requests => req_seats(rr) <= seats(req_trip(rr))) &
  !tt.(tt : trips => occupation(tt) <= seats(tt)) &
  !tt.(tt : trips & trip_status(tt) = open => occupation(tt) < seats(tt)) &
  !tt.(tt : trips & trip_status(tt) = full => occupation(tt) = seats(tt)) &
  !(r1, r2).(r1 : requests & r2 : requests &
             req_status(r1) : {pending, accepted} &
             req_status(r2) : {pending, accepted} &
             req_passenger(r1) = req_passenger(r2) &
             req_trip(r1) = req_trip(r2)
             => r1 = r2) &
  !tt.(tt : trips & trip_status(tt) : {ongoing, finished, cancelled} =>
       not(#rr.(rr : requests & req_trip(rr) = tt & req_status(rr) = pending))) &
  !ii.(ii : 1..history_len => trip_status(hist(ii)) = finished)
INITIALISATION
  users := {} ||
  verified := {} ||
  score := {} ||
  trips := {} ||
  driver := {} ||
  origin := {} ||
  destination := {} ||
  seats := {} ||
  price := {} ||
  trip_status := {} ||
  occupation := {} ||
  requests := {} ||
  req_trip := {} ||
  req_passenger := {} ||
  req_seats := {} ||
  req_status := {} ||
  history_len := 0 ||
  hist := {}
OPERATIONS
  rr <-- register(uu) =
    PRE
      uu : USERS
    THEN
      IF uu /: users THEN
        rr := ok ||
        users := users \/ {uu} ||
        verified := verified <+ {uu |-> FALSE} ||
        score := score <+ {uu |-> 0}
      ELSE
        rr := failed
      END
    END;

  rr <-- verify_user(uu) =
    PRE
      uu : USERS
    THEN
      IF uu : users & verified(uu) = FALSE THEN
        rr := ok ||
        verified := verified <+ {uu |-> TRUE}
      ELSE
        rr := failed
      END
    END;

  rr <-- set_score(uu, nn) =
    PRE
      uu : USERS &
      nn : INT
    THEN
      IF uu : users & nn : 0..5 THEN
        rr := ok ||
        score := score <+ {uu |-> nn}
      ELSE
        rr := failed
      END
    END;

  rr <-- create_trip(tt, dd, oo, dest, nn, pp) =
    PRE
      tt : TRIPS &
      dd : USERS &
      oo : LOCATIONS &
      dest : LOCATIONS &
      nn : NAT &
      pp : NAT
    THEN
      IF tt /: trips &
         dd : users &
         verified(dd) = TRUE &
         oo /= dest &
         nn : 1..max_seats
      THEN
        rr := ok ||
        trips := trips \/ {tt} ||
        driver := driver <+ {tt |-> dd} ||
        origin := origin <+ {tt |-> oo} ||
        destination := destination <+ {tt |-> dest} ||
        seats := seats <+ {tt |-> nn} ||
        price := price <+ {tt |-> pp} ||
        trip_status := trip_status <+ {tt |-> open} ||
        occupation := occupation <+ {tt |-> 0}
      ELSE
        rr := failed
      END
    END;

  rr <-- request_ride(rq, tt, uu, nn) =
    PRE
      rq : REQUESTS &
      tt : TRIPS &
      uu : USERS &
      nn : NAT
    THEN
      IF rq /: requests &
         tt : trips &
         trip_status(tt) = open &
         uu : users &
         verified(uu) = TRUE &
         score(uu) >= min_score &
         uu /= driver(tt) &
         nn : 1..max_seats &
         nn <= seats(tt) &
         occupation(tt) < seats(tt) &
         !r1.(r1 : requests &
               req_trip(r1) = tt &
               req_passenger(r1) = uu
               => req_status(r1) /: {pending, accepted})
      THEN
        rr := ok ||
        requests := requests \/ {rq} ||
        req_trip := req_trip <+ {rq |-> tt} ||
        req_passenger := req_passenger <+ {rq |-> uu} ||
        req_seats := req_seats <+ {rq |-> nn} ||
        req_status := req_status <+ {rq |-> pending}
      ELSE
        rr := failed
      END
    END;

  rr <-- accept_request(rq, uu) =
    PRE
      rq : REQUESTS &
      uu : USERS
    THEN
      IF rq : requests &
         uu : users &
         uu = driver(req_trip(rq)) &
         req_status(rq) = pending &
         trip_status(req_trip(rq)) = open &
         occupation(req_trip(rq)) + req_seats(rq) <= seats(req_trip(rq))
      THEN
        LET tt, others BE
          tt = req_trip(rq) &
          others = (req_trip~[{req_trip(rq)}] /\ req_status~[{pending}]) - {rq}
        IN
          IF occupation(tt) + req_seats(rq) = seats(tt) THEN
            rr := ok ||
            occupation := occupation <+ {tt |-> occupation(tt) + req_seats(rq)} ||
            trip_status := trip_status <+ {tt |-> full} ||
            req_status := (req_status <+ {rq |-> accepted}) <+ (others * {refused})
          ELSE
            rr := ok ||
            occupation := occupation <+ {tt |-> occupation(tt) + req_seats(rq)} ||
            req_status := req_status <+ {rq |-> accepted}
          END
        END
      ELSE
        rr := failed
      END
    END;

  rr <-- refuse_request(rq, uu) =
    PRE
      rq : REQUESTS &
      uu : USERS
    THEN
      IF rq : requests &
         uu : users &
         uu = driver(req_trip(rq)) &
         req_status(rq) = pending
      THEN
        rr := ok ||
        req_status := req_status <+ {rq |-> refused}
      ELSE
        rr := failed
      END
    END;

  rr <-- auto_accept_fitting =
    IF #rq.(rq : requests &
            req_status(rq) = pending &
            trip_status(req_trip(rq)) = open &
            occupation(req_trip(rq)) + req_seats(rq) <= seats(req_trip(rq)))
    THEN
      ANY rq WHERE
        rq : requests &
        req_status(rq) = pending &
        trip_status(req_trip(rq)) = open &
        occupation(req_trip(rq)) + req_seats(rq) <= seats(req_trip(rq))
      THEN
        LET tt, others BE
          tt = req_trip(rq) &
          others = (req_trip~[{req_trip(rq)}] /\ req_status~[{pending}]) - {rq}
        IN
          IF occupation(tt) + req_seats(rq) = seats(tt) THEN
            rr := ok ||
            occupation := occupation <+ {tt |-> occupation(tt) + req_seats(rq)} ||
            trip_status := trip_status <+ {tt |-> full} ||
            req_status := (req_status <+ {rq |-> accepted}) <+ (others * {refused})
          ELSE
            rr := ok ||
            occupation := occupation <+ {tt |-> occupation(tt) + req_seats(rq)} ||
            req_status := req_status <+ {rq |-> accepted}
          END
        END
      END
    ELSE
      rr := failed
    END;

  rr <-- cancel_request(rq, uu) =
    PRE
      rq : REQUESTS &
      uu : USERS
    THEN
      IF rq : requests &
         uu : users &
         uu = req_passenger(rq) &
         req_status(rq) : {pending, accepted} &
         trip_status(req_trip(rq)) : {open, full}
      THEN
        LET tt BE
          tt = req_trip(rq)
        IN
          IF req_status(rq) = accepted THEN
            rr := ok ||
            occupation := occupation <+ {tt |-> occupation(tt) - req_seats(rq)} ||
            trip_status := trip_status <+ {tt |-> open} ||
            req_status := req_status <+ {rq |-> cancelled_req}
          ELSE
            rr := ok ||
            req_status := req_status <+ {rq |-> cancelled_req}
          END
        END
      ELSE
        rr := failed
      END
    END;

  rr <-- cancel_trip(tt, uu) =
    PRE
      tt : TRIPS &
      uu : USERS
    THEN
      IF tt : trips &
         uu : users &
         uu = driver(tt) &
         trip_status(tt) : {open, full}
      THEN
        LET active BE
          active = req_trip~[{tt}] /\ req_status~[{pending, accepted}]
        IN
          rr := ok ||
          trip_status := trip_status <+ {tt |-> cancelled} ||
          occupation := occupation <+ {tt |-> 0} ||
          req_status := req_status <+ (active * {cancelled_req})
        END
      ELSE
        rr := failed
      END
    END;

  rr <-- start_trip(tt, uu) =
    PRE
      tt : TRIPS &
      uu : USERS
    THEN
      IF tt : trips &
         uu : users &
         uu = driver(tt) &
         trip_status(tt) : {open, full} &
         occupation(tt) >= 1
      THEN
        LET pendings BE
          pendings = req_trip~[{tt}] /\ req_status~[{pending}]
        IN
          rr := ok ||
          trip_status := trip_status <+ {tt |-> ongoing} ||
          req_status := req_status <+ (pendings * {refused})
        END
      ELSE
        rr := failed
      END
    END;

  rr <-- finish_trip(tt, uu) =
    PRE
      tt : TRIPS &
      uu : USERS
    THEN
      IF tt : trips &
         uu : users &
         uu = driver(tt) &
         trip_status(tt) = ongoing &
         history_len < max_hist
      THEN
        rr := ok ||
        trip_status := trip_status <+ {tt |-> finished} ||
        history_len := history_len + 1 ||
        hist := hist <+ {(history_len + 1) |-> tt}
      ELSE
        rr := failed
      END
    END;

  nn <-- remaining_seats(tt) =
    PRE
      tt : TRIPS &
      tt : trips
    THEN
      nn := seats(tt) - occupation(tt)
    END;

  bb <-- user_exists(uu) =
    PRE
      uu : USERS
    THEN
      IF uu : users THEN
        bb := TRUE
      ELSE
        bb := FALSE
      END
    END;

  bb <-- trip_exists(tt) =
    PRE
      tt : TRIPS
    THEN
      IF tt : trips THEN
        bb := TRUE
      ELSE
        bb := FALSE
      END
    END;

  bb <-- request_exists(rq) =
    PRE
      rq : REQUESTS
    THEN
      IF rq : requests THEN
        bb := TRUE
      ELSE
        bb := FALSE
      END
    END;

  bb <-- is_verified(uu) =
    PRE
      uu : USERS &
      uu : users
    THEN
      bb := verified(uu)
    END;

  nn <-- user_score(uu) =
    PRE
      uu : USERS &
      uu : users
    THEN
      nn := score(uu)
    END;

  st <-- get_trip_status(tt) =
    PRE
      tt : TRIPS &
      tt : trips
    THEN
      st := trip_status(tt)
    END;

  st <-- get_req_status(rq) =
    PRE
      rq : REQUESTS &
      rq : requests
    THEN
      st := req_status(rq)
    END;

  nn <-- get_req_seats(rq) =
    PRE
      rq : REQUESTS &
      rq : requests
    THEN
      nn := req_seats(rq)
    END;

  bb <-- is_accepted_on(tt, uu) =
    PRE
      tt : TRIPS &
      uu : USERS &
      tt : trips &
      uu : users
    THEN
      IF #rq.(rq : requests &
              req_trip(rq) = tt &
              req_passenger(rq) = uu &
              req_status(rq) = accepted)
      THEN
        bb := TRUE
      ELSE
        bb := FALSE
      END
    END;

  dd <-- get_driver(tt) =
    PRE
      tt : TRIPS &
      tt : trips
    THEN
      dd := driver(tt)
    END;

  oo <-- get_origin(tt) =
    PRE
      tt : TRIPS &
      tt : trips
    THEN
      oo := origin(tt)
    END;

  de <-- get_destination(tt) =
    PRE
      tt : TRIPS &
      tt : trips
    THEN
      de := destination(tt)
    END;

  pp <-- get_price(tt) =
    PRE
      tt : TRIPS &
      tt : trips
    THEN
      pp := price(tt)
    END;

  nn <-- history_length =
    BEGIN
      nn := history_len
    END;

  tt <-- history_at(ii) =
    PRE
      ii : 1..max_hist &
      ii : 1..history_len
    THEN
      tt := hist(ii)
    END;

  nn <-- history_position(tt) =
    PRE
      tt : TRIPS &
      tt : trips &
      trip_status(tt) = finished &
      tt : ran(hist)
    THEN
      ANY ii WHERE
        ii : 1..history_len &
        hist(ii) = tt
      THEN
        nn := ii
      END
    END
END
