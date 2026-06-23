(* test_ties.sml -- deterministic tie-breaking by ascending docid.

   When two documents earn the same BM25 score, the ranking must still be a
   total, reproducible order. The contract is: sort by score descending, and
   break ties by *ascending* docid.

   We build three documents that are byte-for-byte identical in content (hence
   identical length and term frequency, hence identical score for any query),
   and we deliberately add them out of docid order (5, then 2, then 9) to prove
   that the tie-break depends on the docid, not on insertion order. A fourth,
   higher-scoring document is added to confirm score still dominates the docid
   tie-break. *)

structure TieTests =
struct
  open Support
  structure B = Bm25

  val corpus =
    let
      val a = B.addDoc B.empty 5 ["x", "y"]
      val b = B.addDoc a 2 ["x", "y"]
      val c = B.addDoc b 9 ["x", "y"]
      (* doc 1 has the query term twice -> strictly higher score than the ties *)
      val d = B.addDoc c 1 ["x", "x", "y"]
    in
      d
    end

  fun run () =
    let
      val () = Harness.section "ties: equal scores broken by ascending docid"
      val ranked = B.score corpus { k1 = 1.2, b = 0.75 } ["x"]
      val order = List.map (fn (d, _) => d) ranked
      (* doc 1 (tf=2) ranks first; the three tied docs follow in ascending id. *)
      val () = Harness.checkIntList "order = [1,2,5,9]" ([1, 2, 5, 9], order)

      val () = Harness.section "ties: tied docs carry identical scores"
      fun s d = case List.find (fn (d', _) => d' = d) ranked of SOME (_, v) => v | NONE => ~1.0
      val () = checkApprox "score d2 = score d5" (s 2, s 5)
      val () = checkApprox "score d5 = score d9" (s 5, s 9)
      val () = Harness.check "top doc strictly outscores the ties" (s 1 > s 2)
    in
      ()
    end
end
