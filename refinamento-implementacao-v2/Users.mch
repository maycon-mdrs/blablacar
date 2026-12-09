MACHINE Users
SEES
  Blablacar_ctx
VARIABLES
  u_users,
  u_verified,
  u_score
INVARIANT
  u_users <: USERS &
  u_verified : u_users --> BOOL &
  u_score : u_users --> 0..5
INITIALISATION
  u_users := {} ||
  u_verified := {} ||
  u_score := {}
OPERATIONS
  rr <-- u_register(uu) =
    PRE
      uu : USERS
    THEN
      IF uu /: u_users THEN
        rr := ok ||
        u_users := u_users \/ {uu} ||
        u_verified := u_verified <+ {uu |-> FALSE} ||
        u_score := u_score <+ {uu |-> 0}
      ELSE
        rr := failed
      END
    END;

  rr <-- u_verify_user(uu) =
    PRE
      uu : USERS
    THEN
      IF uu : u_users & u_verified(uu) = FALSE THEN
        rr := ok ||
        u_verified := u_verified <+ {uu |-> TRUE}
      ELSE
        rr := failed
      END
    END;

  rr <-- u_set_score(uu, nn) =
    PRE
      uu : USERS &
      nn : INT
    THEN
      IF uu : u_users & nn : 0..5 THEN
        rr := ok ||
        u_score := u_score <+ {uu |-> nn}
      ELSE
        rr := failed
      END
    END;

  bb <-- u_is_verified(uu) =
    PRE
      uu : USERS &
      uu : u_users
    THEN
      bb := u_verified(uu)
    END;

  nn <-- u_user_score(uu) =
    PRE
      uu : USERS &
      uu : u_users
    THEN
      nn := u_score(uu)
    END;

  bb <-- u_user_exists(uu) =
    PRE
      uu : USERS
    THEN
      IF uu : u_users THEN
        bb := TRUE
      ELSE
        bb := FALSE
      END
    END
END
