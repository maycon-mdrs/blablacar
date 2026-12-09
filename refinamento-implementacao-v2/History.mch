MACHINE History
SEES
  Blablacar_ctx
VARIABLES
  h_history_len,
  h_hist
INVARIANT
  h_history_len : 0..max_hist &
  h_hist : 1..h_history_len >-> TRIPS
INITIALISATION
  h_history_len := 0 ||
  h_hist := {}
OPERATIONS
  rr <-- append(tt) =
    PRE
      tt : TRIPS
    THEN
      IF h_history_len < max_hist &
         tt /: ran(h_hist)
      THEN
        rr := ok ||
        h_history_len := h_history_len + 1 ||
        h_hist := h_hist <+ {(h_history_len + 1) |-> tt}
      ELSE
        rr := failed
      END
    END;

  nn <-- h_history_length =
    BEGIN
      nn := h_history_len
    END;

  tt <-- h_history_at(ii) =
    PRE
      ii : 1..max_hist &
      ii : 1..h_history_len
    THEN
      tt := h_hist(ii)
    END;

  nn <-- h_history_position(tt) =
    PRE
      tt : TRIPS &
      tt : ran(h_hist)
    THEN
      nn := (h_hist~)(tt)
    END
END
