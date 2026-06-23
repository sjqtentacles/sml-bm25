(* test_lengthnorm.sml -- document-length normalization.

   At equal term frequency, BM25 penalizes longer documents: the `b` parameter
   blends the document length |d| against the corpus average avgdl in the
   denominator. We build a 2-doc corpus in which the query term "x" occurs
   exactly once in each document (so f and idf are identical), but the
   documents differ in length:

     doc 0: x a b           (|d| = 3, the short doc)
     doc 1: x a b c d e     (|d| = 6, the long doc)

   avgdl = 4.5, df(x) = 2. With k1 = 1.2, b = 0.75 the hand-computed scores are
     short doc 0 -> 0.21110917...
     long  doc 1 -> 0.16044297...
   so the shorter document scores strictly higher. With b = 0 (normalization
   off) the two scores must be exactly equal. *)

structure LengthNormTests =
struct
  open Support
  structure B = Bm25

  val corpus =
    let
      val i0 = B.addDoc B.empty 0 ["x", "a", "b"]
      val i1 = B.addDoc i0 1 ["x", "a", "b", "c", "d", "e"]
    in
      i1
    end

  fun lookup (d, ranked) =
    case List.find (fn (d', _) => d' = d) ranked of
      SOME (_, s) => s
    | NONE => ~1.0

  fun run () =
    let
      val () = Harness.section "length norm: longer doc scores lower (b = 0.75)"
      val ranked = B.score corpus { k1 = 1.2, b = 0.75 } ["x"]
      val sShort = lookup (0, ranked)
      val sLong = lookup (1, ranked)
      val () = checkApprox "short doc score" (0.21110917102457905, sShort)
      val () = checkApprox "long doc score" (0.16044296997868007, sLong)
      val () = Harness.check "short doc outranks long doc" (sShort > sLong)
      val () = Harness.checkIntList "ranking is [short, long] = [0,1]"
                 ([0, 1], List.map (fn (d, _) => d) ranked)

      val () = Harness.section "length norm: b = 0 disables normalization"
      val flat = B.score corpus { k1 = 1.2, b = 0.0 } ["x"]
      val () = checkApprox "equal scores when b = 0"
                 (lookup (0, flat), lookup (1, flat))
    in
      ()
    end
end
