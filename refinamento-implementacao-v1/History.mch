MACHINE History
SEES
  Blablacar_ctx
VARIABLES
  h_len,
  h_seq
INVARIANT
  h_len : 0..max_hist &
  h_seq : 1..h_len >-> TRIPS
INITIALISATION
  h_len := 0 ||
  h_seq := {}
OPERATIONS
  rr <-- append(tt) =
    IF tt : TRIPS &
       h_len < max_hist &
       tt /: ran(h_seq)
    THEN
      rr := ok ||
      h_len := h_len + 1 ||
      h_seq := h_seq <+ {(h_len + 1) |-> tt}
    ELSE
      rr := failed
    END;

  nn <-- h_history_length =
    BEGIN
      nn := h_len
    END;

  tt <-- h_history_at(ii) =
    PRE
      ii : 1..h_len
    THEN
      tt := h_seq(ii)
    END;

  nn <-- h_history_position(tt) =
    PRE
      tt : TRIPS &
      tt : ran(h_seq)
    THEN
      ANY ii WHERE
        ii : 1..h_len &
        h_seq(ii) = tt
      THEN
        nn := ii
      END
    END
END
