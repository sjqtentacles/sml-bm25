(* test_score.sml -- end-to-end BM25 scoring and ranking on the shared corpus.

   Query ["cat", "sat"] with k1 = 1.2, b = 0.75 (avgdl = 13/3). Hand-computed
   per-document scores (sum of the per-term BM25 contributions):

     doc 0 (the cat sat on the mat, |d|=6):
       f(cat)=1, f(sat)=1 -> 0.81221171...
     doc 1 (the dog sat,           |d|=3):
       f(cat)=0, f(sat)=1 -> 0.53768415...
     doc 2 (the cat cat ran,       |d|=4):
       f(cat)=2, f(sat)=0 -> 0.66054564...

   so the ranking is doc 0 > doc 2 > doc 1. *)

structure ScoreTests =
struct
  open Support
  structure B = Bm25

  val corpus =
    let
      val i0 = B.addDoc B.empty 0 ["the", "cat", "sat", "on", "the", "mat"]
      val i1 = B.addDoc i0 1 ["the", "dog", "sat"]
      val i2 = B.addDoc i1 2 ["the", "cat", "cat", "ran"]
    in
      i2
    end

  val params : B.params = { k1 = 1.2, b = 0.75 }

  fun lookup (d, ranked) =
    case List.find (fn (d', _) => d' = d) ranked of
      SOME (_, s) => s
    | NONE => ~1.0

  fun run () =
    let
      val ranked = B.score corpus params ["cat", "sat"]
      val docOrder = List.map (fn (d, _) => d) ranked

      val () = Harness.section "score: hand-computed BM25 values"
      val () = checkApprox "score d0 cat+sat" (0.8122117097539602, lookup (0, ranked))
      val () = checkApprox "score d1 sat only" (0.5376841518571216, lookup (1, ranked))
      val () = checkApprox "score d2 cat only" (0.660545641102115, lookup (2, ranked))

      val () = Harness.section "score: ranking order (descending score)"
      val () = Harness.checkIntList "ranked docids = [0,2,1]" ([0, 2, 1], docOrder)
      val () = Harness.checkInt "all three docs matched" (3, List.length ranked)

      val () = Harness.section "score: query edge cases"
      val () = Harness.checkInt "missing term -> no matches" (0, List.length (B.score corpus params ["zzz"]))
      val () = Harness.checkInt "empty query -> no matches" (0, List.length (B.score corpus params []))
      val () = Harness.checkInt "empty-string term ignored" (0, List.length (B.score corpus params [""]))
      (* A single-term query: "cat" hits docs 0 and 2; doc 2 (tf=2) outranks 0. *)
      val catOnly = List.map (fn (d, _) => d) (B.score corpus params ["cat"])
      val () = Harness.checkIntList "query [cat] -> [2,0]" ([2, 0], catOnly)

      val () = Harness.section "score: duplicate query terms counted once"
      val once = B.score corpus params ["cat"]
      val twice = B.score corpus params ["cat", "cat"]
      val () = checkApprox "repeating a query term does not change its score"
                 (lookup (2, once), lookup (2, twice))
    in
      ()
    end
end
