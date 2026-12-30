(* bm25.sml

   Implementation of `BM25` as a pure, opaque `Bm25` structure built on top of
   the vendored `InvertedIndex`.

   The whole thing is Basis-library `int`/`real`/`string` values threaded
   through pure helpers, so results are deterministic and identical under MLton
   and Poly/ML. There is no FFI, no wall-clock, no randomness, and no mutable
   state.

   Representation
   --------------
   We keep two complementary things:

     - `ii`: the vendored `InvertedIndex`, which owns the corpus and answers
       "which documents contain term t" (via `postings`) in ascending docid
       order. We use it for the document-frequency n(t) and the candidate set
       for a query.

     - `docs`: an association list mapping each docid to its token list, kept so
       we can recover per-document term frequencies f(t,d) and lengths |d| --
       information the index abstracts away. Re-adding a docid replaces its
       entry (last write wins), mirroring the index.

   Both stores are updated together in `addDoc`, so they never disagree. *)

structure Bm25 :> BM25 =
struct
  structure II = InvertedIndex

  type params = { k1 : real, b : real }

  type index =
    { ii   : II.t
    , docs : (int * string list) list }   (* docid -> its tokens *)

  val empty : index = { ii = II.empty, docs = [] }

  fun addDoc (idx : index) docid tokens : index =
    let
      val { ii, docs } = idx
      (* The index never matches "", so it must not count toward |d| either. *)
      val tokens = List.filter (fn t => t <> "") tokens
      val docs' = (docid, tokens) :: List.filter (fn (d, _) => d <> docid) docs
    in
      { ii = II.addDoc ii docid tokens, docs = docs' }
    end

  fun numDocs (idx : index) = List.length (#docs idx)

  fun tokensOf (idx : index) docid =
    case List.find (fn (d, _) => d = docid) (#docs idx) of
      SOME (_, ts) => ts
    | NONE => []

  fun docLength (idx : index) docid = List.length (tokensOf idx docid)

  fun avgDocLength (idx : index) =
    let
      val n = numDocs idx
      val total = List.foldl (fn ((_, ts), acc) => acc + List.length ts) 0 (#docs idx)
    in
      if n = 0 then 0.0 else real total / real n
    end

  (* n(t): how many documents contain `term`. The index's postings are the
     ascending, duplicate-free docids that contain the term, so its length is
     exactly the document frequency. *)
  fun docFreq (idx : index) term = List.length (II.postings (#ii idx) term)

  (* idf(t) = ln( (N - n(t) + 0.5) / (n(t) + 0.5) + 1 ). *)
  fun idf (idx : index) term =
    let
      val bigN = real (numDocs idx)
      val n = real (docFreq idx term)
    in
      Math.ln ((bigN - n + 0.5) / (n + 0.5) + 1.0)
    end

  (* f(t,d): occurrences of `term` in document `docid`. *)
  fun termFreq (idx : index) (term, docid) =
    List.foldl (fn (tok, acc) => if tok = term then acc + 1 else acc)
      0 (tokensOf idx docid)

  (* BM25 contribution of a single query term to a single document. *)
  fun contribution (idx : index) ({ k1, b } : params) avgdl (term, docid) =
    let
      val f = real (termFreq idx (term, docid))
    in
      if f <= 0.0 then 0.0
      else
        let
          val dl = real (docLength idx docid)
          val denom = f + k1 * (1.0 - b + b * dl / avgdl)
        in
          idf idx term * (f * (k1 + 1.0)) / denom
        end
    end

  (* ---- deterministic ranking ---- *)

  (* Distinct query terms, preserving nothing about order (scores are summed,
     so order is irrelevant); the empty string never matches anything. *)
  fun distinct [] = []
    | distinct (x :: xs) =
        if List.exists (fn y => y = x) xs then distinct xs else x :: distinct xs

  (* Candidate docids: the union (ascending, distinct) of the postings of every
     query term -- exactly the documents that can earn a positive score. *)
  fun union ([], ys) = ys
    | union (xs, []) = xs
    | union (x :: xs, y :: ys) =
        if x < y then x :: union (xs, y :: ys)
        else if x > y then y :: union (x :: xs, ys)
        else x :: union (xs, ys)

  (* Insertion sort by score descending, ties broken by ascending docid. The
     candidate list arrives in ascending docid order, so a *stable* descending
     sort already breaks score ties by ascending docid; we make the tie rule
     explicit rather than relying on stability. *)
  fun rank pairs =
    let
      fun gt ((d1, s1), (d2, s2)) =
        s1 > s2 orelse (Real.== (s1, s2) andalso d1 < d2)
      fun insert (p, []) = [p]
        | insert (p, q :: rest) =
            if gt (p, q) then p :: q :: rest else q :: insert (p, rest)
    in
      List.foldr (fn (p, acc) => insert (p, acc)) [] pairs
    end

  fun score (idx : index) (params : params) terms =
    let
      val qterms = List.filter (fn t => t <> "") (distinct terms)
      val avgdl = avgDocLength idx
      val candidates =
        List.foldl (fn (t, acc) => union (II.postings (#ii idx) t, acc)) [] qterms
      val scored =
        List.map
          (fn d =>
             (d, List.foldl
                   (fn (t, acc) => acc + contribution idx params avgdl (t, d))
                   0.0 qterms))
          candidates
      (* Keep only positively-scored docs (a candidate always matches at least
         one term, so its score is positive whenever avgdl > 0). *)
      val matched = List.filter (fn (_, s) => s > 0.0) scored
    in
      rank matched
    end
end
