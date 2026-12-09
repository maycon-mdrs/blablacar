MACHINE Trips
SEES
  Blablacar_ctx
VARIABLES
  t_trips,
  t_driver,
  t_origin,
  t_destination,
  t_seats,
  t_price,
  t_trip_status,
  t_occupation
INVARIANT
  t_trips <: TRIPS &
  t_driver : t_trips --> USERS &
  t_origin : t_trips --> LOCATIONS &
  t_destination : t_trips --> LOCATIONS &
  t_seats : t_trips --> 1..max_seats &
  t_price : t_trips --> NAT &
  t_trip_status : t_trips --> TRIP_STATUS &
  t_occupation : t_trips --> 0..max_seats &
  !tt.(tt : t_trips => t_origin(tt) /= t_destination(tt)) &
  !tt.(tt : t_trips => t_occupation(tt) <= t_seats(tt)) &
  !tt.(tt : t_trips & t_trip_status(tt) = open => t_occupation(tt) < t_seats(tt)) &
  !tt.(tt : t_trips & t_trip_status(tt) = full => t_occupation(tt) = t_seats(tt))
INITIALISATION
  t_trips := {} ||
  t_driver := {} ||
  t_origin := {} ||
  t_destination := {} ||
  t_seats := {} ||
  t_price := {} ||
  t_trip_status := {} ||
  t_occupation := {}
OPERATIONS
  rr <-- t_create_trip(tt, dd, oo, dest, nn, pp) =
    PRE
      tt : TRIPS &
      dd : USERS &
      oo : LOCATIONS &
      dest : LOCATIONS &
      nn : NAT &
      pp : NAT
    THEN
      IF tt /: t_trips &
         oo /= dest &
         nn : 1..max_seats
      THEN
        rr := ok ||
        t_trips := t_trips \/ {tt} ||
        t_driver := t_driver <+ {tt |-> dd} ||
        t_origin := t_origin <+ {tt |-> oo} ||
        t_destination := t_destination <+ {tt |-> dest} ||
        t_seats := t_seats <+ {tt |-> nn} ||
        t_price := t_price <+ {tt |-> pp} ||
        t_trip_status := t_trip_status <+ {tt |-> open} ||
        t_occupation := t_occupation <+ {tt |-> 0}
      ELSE
        rr := failed
      END
    END;

  rr <-- add_occupation(tt, nn) =
    PRE
      tt : TRIPS &
      nn : NAT
    THEN
      IF tt : t_trips &
         t_trip_status(tt) = open &
         nn : 1..max_seats &
         t_occupation(tt) + nn <= t_seats(tt)
      THEN
        IF t_occupation(tt) + nn = t_seats(tt) THEN
          rr := ok ||
          t_occupation := t_occupation <+ {tt |-> t_occupation(tt) + nn} ||
          t_trip_status := t_trip_status <+ {tt |-> full}
        ELSE
          rr := ok ||
          t_occupation := t_occupation <+ {tt |-> t_occupation(tt) + nn}
        END
      ELSE
        rr := failed
      END
    END;

  rr <-- release_occupation(tt, nn) =
    PRE
      tt : TRIPS &
      nn : NAT
    THEN
      IF tt : t_trips &
         t_trip_status(tt) : {open, full} &
         nn : 1..max_seats &
         t_occupation(tt) >= nn
      THEN
        rr := ok ||
        t_occupation := t_occupation <+ {tt |-> t_occupation(tt) - nn} ||
        t_trip_status := t_trip_status <+ {tt |-> open}
      ELSE
        rr := failed
      END
    END;

  rr <-- clear_occupation(tt) =
    PRE
      tt : TRIPS
    THEN
      IF tt : t_trips & t_trip_status(tt) : {open, full} THEN
        rr := ok ||
        t_occupation := t_occupation <+ {tt |-> 0} ||
        t_trip_status := t_trip_status <+ {tt |-> cancelled}
      ELSE
        rr := failed
      END
    END;

  rr <-- set_ongoing(tt) =
    PRE
      tt : TRIPS
    THEN
      IF tt : t_trips &
         t_trip_status(tt) : {open, full} &
         t_occupation(tt) >= 1
      THEN
        rr := ok ||
        t_trip_status := t_trip_status <+ {tt |-> ongoing}
      ELSE
        rr := failed
      END
    END;

  rr <-- set_finished(tt) =
    PRE
      tt : TRIPS
    THEN
      IF tt : t_trips & t_trip_status(tt) = ongoing THEN
        rr := ok ||
        t_trip_status := t_trip_status <+ {tt |-> finished}
      ELSE
        rr := failed
      END
    END;

  nn <-- t_remaining_seats(tt) =
    PRE
      tt : TRIPS &
      tt : t_trips
    THEN
      nn := t_seats(tt) - t_occupation(tt)
    END;

  st <-- t_get_trip_status(tt) =
    PRE
      tt : TRIPS &
      tt : t_trips
    THEN
      st := t_trip_status(tt)
    END;

  dd <-- t_get_driver(tt) =
    PRE
      tt : TRIPS &
      tt : t_trips
    THEN
      dd := t_driver(tt)
    END;

  oo <-- t_get_origin(tt) =
    PRE
      tt : TRIPS &
      tt : t_trips
    THEN
      oo := t_origin(tt)
    END;

  de <-- t_get_destination(tt) =
    PRE
      tt : TRIPS &
      tt : t_trips
    THEN
      de := t_destination(tt)
    END;

  pp <-- t_get_price(tt) =
    PRE
      tt : TRIPS &
      tt : t_trips
    THEN
      pp := t_price(tt)
    END;

  nn <-- t_get_seats(tt) =
    PRE
      tt : TRIPS &
      tt : t_trips
    THEN
      nn := t_seats(tt)
    END;

  nn <-- t_get_occupation(tt) =
    PRE
      tt : TRIPS &
      tt : t_trips
    THEN
      nn := t_occupation(tt)
    END;

  bb <-- t_trip_exists(tt) =
    PRE
      tt : TRIPS
    THEN
      IF tt : t_trips THEN
        bb := TRUE
      ELSE
        bb := FALSE
      END
    END
END
