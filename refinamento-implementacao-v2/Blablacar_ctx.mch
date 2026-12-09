MACHINE
  Blablacar_ctx
SETS
  TRIP_STATUS = {open, full, ongoing, finished, cancelled};
  REQ_STATUS = {pending, accepted, refused, cancelled_req};
  REPORT = {ok, failed}
CONSTANTS
  USERS,
  TRIPS,
  LOCATIONS,
  REQUESTS,
  min_score,
  max_seats,
  max_hist,
  user0,
  trip0,
  loc0,
  req0
PROPERTIES
  USERS = 1..20 &
  TRIPS = 1..50 &
  LOCATIONS = 1..30 &
  REQUESTS = 1..100 &
  min_score : 0..5 &
  min_score = 0 &
  max_seats : NAT1 &
  max_seats = 8 &
  max_hist : NAT1 &
  max_hist = 50 &
  user0 : USERS &
  user0 = 1 &
  trip0 : TRIPS &
  trip0 = 1 &
  loc0 : LOCATIONS &
  loc0 = 1 &
  req0 : REQUESTS &
  req0 = 1
END
