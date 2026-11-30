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
  driver : trips --> users &
  origin : trips --> LOCATIONS &
  destination : trips --> LOCATIONS &
  seats : trips --> 1..max_seats &
  price : trips --> NAT &
  trip_status : trips --> TRIP_STATUS &
  occupation : trips --> 0..max_seats &
  requests <: REQUESTS &
  req_trip : requests --> trips &
  req_passenger : requests --> users &
  req_seats : requests --> 1..max_seats &
  req_status : requests --> REQ_STATUS &
  history_len : NAT &
  hist : 1..history_len >-> trips &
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
  register(uu) =
    PRE
      uu : USERS &
      uu /: users
    THEN
      users := users \/ {uu} ||
      verified := verified <+ {uu |-> FALSE} ||
      score := score <+ {uu |-> 0}
    END;

  verify_user(uu) =
    PRE
      uu : USERS &
      uu : users &
      verified(uu) = FALSE
    THEN
      verified := verified <+ {uu |-> TRUE}
    END;

  set_score(uu, nn) =
    PRE
      uu : users &
      nn : 0..5
    THEN
      score := score <+ {uu |-> nn}
    END;

  create_trip(tt, dd, oo, dest, nn, pp) =
    PRE
      tt : TRIPS &
      tt /: trips &
      dd : USERS &
      dd : users &
      verified(dd) = TRUE &
      oo : LOCATIONS &
      dest : LOCATIONS &
      oo /= dest &
      nn : 1..max_seats &
      pp : NAT
    THEN
      trips := trips \/ {tt} ||
      driver := driver <+ {tt |-> dd} ||
      origin := origin <+ {tt |-> oo} ||
      destination := destination <+ {tt |-> dest} ||
      seats := seats <+ {tt |-> nn} ||
      price := price <+ {tt |-> pp} ||
      trip_status := trip_status <+ {tt |-> open} ||
      occupation := occupation <+ {tt |-> 0}
    END;

  request_ride(rr, tt, uu, nn) =
    PRE
      rr : REQUESTS &
      rr /: requests &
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
      requests := requests \/ {rr} ||
      req_trip := req_trip <+ {rr |-> tt} ||
      req_passenger := req_passenger <+ {rr |-> uu} ||
      req_seats := req_seats <+ {rr |-> nn} ||
      req_status := req_status <+ {rr |-> pending}
    END;

  accept_request(rr) =
    PRE
      rr : requests &
      req_status(rr) = pending &
      trip_status(req_trip(rr)) = open &
      occupation(req_trip(rr)) + req_seats(rr) <= seats(req_trip(rr))
    THEN
      LET tt, others BE
        tt = req_trip(rr) &
        others = (req_trip~[{req_trip(rr)}] /\ req_status~[{pending}]) - {rr}
      IN
        IF occupation(tt) + req_seats(rr) = seats(tt) THEN
          occupation := occupation <+ {tt |-> occupation(tt) + req_seats(rr)} ||
          trip_status := trip_status <+ {tt |-> full} ||
          req_status := (req_status <+ {rr |-> accepted}) <+ (others * {refused})
        ELSE
          occupation := occupation <+ {tt |-> occupation(tt) + req_seats(rr)} ||
          req_status := req_status <+ {rr |-> accepted}
        END
      END
    END;

  refuse_request(rr) =
    PRE
      rr : requests &
      req_status(rr) = pending
    THEN
      req_status := req_status <+ {rr |-> refused}
    END;

  auto_accept_fitting =
    PRE
      #rr.(rr : requests &
           req_status(rr) = pending &
           trip_status(req_trip(rr)) = open &
           occupation(req_trip(rr)) + req_seats(rr) <= seats(req_trip(rr)))
    THEN
      ANY rr WHERE
        rr : requests &
        req_status(rr) = pending &
        trip_status(req_trip(rr)) = open &
        occupation(req_trip(rr)) + req_seats(rr) <= seats(req_trip(rr))
      THEN
        LET tt, others BE
          tt = req_trip(rr) &
          others = (req_trip~[{req_trip(rr)}] /\ req_status~[{pending}]) - {rr}
        IN
          IF occupation(tt) + req_seats(rr) = seats(tt) THEN
            occupation := occupation <+ {tt |-> occupation(tt) + req_seats(rr)} ||
            trip_status := trip_status <+ {tt |-> full} ||
            req_status := (req_status <+ {rr |-> accepted}) <+ (others * {refused})
          ELSE
            occupation := occupation <+ {tt |-> occupation(tt) + req_seats(rr)} ||
            req_status := req_status <+ {rr |-> accepted}
          END
        END
      END
    END;

  cancel_request(rr) =
    PRE
      rr : requests &
      req_status(rr) : {pending, accepted} &
      trip_status(req_trip(rr)) : {open, full}
    THEN
      LET tt BE
        tt = req_trip(rr)
      IN
        IF req_status(rr) = accepted THEN
          occupation := occupation <+ {tt |-> occupation(tt) - req_seats(rr)} ||
          trip_status := trip_status <+ {tt |-> open} ||
          req_status := req_status <+ {rr |-> cancelled_req}
        ELSE
          req_status := req_status <+ {rr |-> cancelled_req}
        END
      END
    END;

  cancel_trip(tt) =
    PRE
      tt : trips &
      trip_status(tt) : {open, full}
    THEN
      LET active BE
        active = req_trip~[{tt}] /\ req_status~[{pending, accepted}]
      IN
        trip_status := trip_status <+ {tt |-> cancelled} ||
        occupation := occupation <+ {tt |-> 0} ||
        req_status := req_status <+ (active * {cancelled_req})
      END
    END;

  start_trip(tt) =
    PRE
      tt : trips &
      trip_status(tt) : {open, full} &
      occupation(tt) >= 1
    THEN
      LET pendings BE
        pendings = req_trip~[{tt}] /\ req_status~[{pending}]
      IN
        trip_status := trip_status <+ {tt |-> ongoing} ||
        req_status := req_status <+ (pendings * {refused})
      END
    END;

  finish_trip(tt) =
    PRE
      tt : trips &
      trip_status(tt) = ongoing
    THEN
      trip_status := trip_status <+ {tt |-> finished} ||
      history_len := history_len + 1 ||
      hist := hist <+ {(history_len + 1) |-> tt}
    END;

  nn <-- remaining_seats(tt) =
    PRE
      tt : trips
    THEN
      nn := seats(tt) - occupation(tt)
    END;

  bb <-- is_verified(uu) =
    PRE
      uu : users
    THEN
      bb := verified(uu)
    END;

  nn <-- user_score(uu) =
    PRE
      uu : users
    THEN
      nn := score(uu)
    END;

  st <-- get_trip_status(tt) =
    PRE
      tt : trips
    THEN
      st := trip_status(tt)
    END;

  st <-- get_req_status(rr) =
    PRE
      rr : requests
    THEN
      st := req_status(rr)
    END;

  nn <-- get_req_seats(rr) =
    PRE
      rr : requests
    THEN
      nn := req_seats(rr)
    END;

  bb <-- is_accepted_on(tt, uu) =
    PRE
      tt : trips &
      uu : users
    THEN
      IF #rr.(rr : requests &
              req_trip(rr) = tt &
              req_passenger(rr) = uu &
              req_status(rr) = accepted)
      THEN
        bb := TRUE
      ELSE
        bb := FALSE
      END
    END;

  dd <-- get_driver(tt) =
    PRE
      tt : trips
    THEN
      dd := driver(tt)
    END;

  oo <-- get_origin(tt) =
    PRE
      tt : trips
    THEN
      oo := origin(tt)
    END;

  de <-- get_destination(tt) =
    PRE
      tt : trips
    THEN
      de := destination(tt)
    END;

  pp <-- get_price(tt) =
    PRE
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
      ii : 1..history_len
    THEN
      tt := hist(ii)
    END;

  nn <-- history_position(tt) =
    PRE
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
