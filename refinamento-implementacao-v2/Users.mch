MACHINE Users
SEES
  Blablacar_ctx
VARIABLES
  u_set,
  u_verified,
  u_score
INVARIANT
  u_set <: USERS &
  u_verified : u_set --> BOOL &
  u_score : u_set --> 0..5
INITIALISATION
  u_set := {} ||
  u_verified := {} ||
  u_score := {}
OPERATIONS
  rr <-- u_register(uu) =
    IF uu : USERS & uu /: u_set THEN
      rr := ok ||
      u_set := u_set \/ {uu} ||
      u_verified := u_verified <+ {uu |-> FALSE} ||
      u_score := u_score <+ {uu |-> 0}
    ELSE
      rr := failed
    END;

  rr <-- u_verify_user(uu) =
    IF uu : u_set & u_verified(uu) = FALSE THEN
      rr := ok ||
      u_verified := u_verified <+ {uu |-> TRUE}
    ELSE
      rr := failed
    END;

  rr <-- u_set_score(uu, nn) =
    IF uu : u_set & nn : 0..5 THEN
      rr := ok ||
      u_score := u_score <+ {uu |-> nn}
    ELSE
      rr := failed
    END;

  bb <-- u_is_verified(uu) =
    PRE
      uu : u_set
    THEN
      bb := u_verified(uu)
    END;

  nn <-- u_user_score(uu) =
    PRE
      uu : u_set
    THEN
      nn := u_score(uu)
    END;

  bb <-- user_exists(uu) =
    PRE
      uu : USERS
    THEN
      IF uu : u_set THEN
        bb := TRUE
      ELSE
        bb := FALSE
      END
    END
END
