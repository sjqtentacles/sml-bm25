(* bm25.sig

   Okapi BM25 (and the TF-IDF building blocks it is made of) in pure Standard
   ML, layered on top of the vendored `sml-invertedindex` library: a corpus is
   a set of documents added as ordered token lists, and `score` ranks those
   documents against a free-text query.

   Everything is built on Basis-library `int`/`real`/`string` values threaded
   through pure helpers and the deterministic `InvertedIndex`, so the structure
   is deterministic and behaves identically under MLton and Poly/ML. There is
   no FFI, no wall-clock, no ambient randomness, and no threads: the same
   sequence of `addDoc` calls and the same query always produce the same ranked
   answer across runs, machines, and compilers.

   Conventions:
     - Document ids are arbitrary `int`s supplied by the caller; re-adding an
       id replaces that document (last write wins), inheriting the underlying
       index's semantics.
     - `score` returns `(docid, score)` pairs sorted by score *descending*,
       with ties broken by *ascending* docid, so the ranking is total and
       deterministic. Only documents that match at least one query term (i.e.
       have positive accumulated score) are returned.
     - All scores are `real`; callers comparing them in tests must use a
       tolerance, never string or structural equality on reals.

   BM25 definition (the standard Okapi form used here): for a document d and a
   query term t with term frequency f(t,d) and document length |d|,

       contribution(t,d) =
         idf(t) * ( f(t,d) * (k1 + 1) )
                  -----------------------------------------
                  ( f(t,d) + k1 * (1 - b + b * |d|/avgdl) )

   and `score` sums the contributions over the (distinct) query terms, where

       idf(t) = ln( (N - n(t) + 0.5) / (n(t) + 0.5) + 1 )

   with N the number of documents, n(t) the number of documents containing t,
   avgdl the mean document length, and k1, b the usual free parameters. *)

signature BM25 =
sig
  (* A corpus: the documents to be ranked. Build it with `empty`/`addDoc`. *)
  type index

  (* BM25 free parameters: term-frequency saturation `k1` and length-
     normalization strength `b` (b = 0 disables length normalization, b = 1
     applies it fully). *)
  type params = { k1 : real, b : real }

  (* The empty corpus: no documents. *)
  val empty : index

  (* `addDoc idx docid tokens` records `tokens` (in order) under `docid`.
     Re-adding an existing `docid` replaces its previous tokens. Empty-string
     tokens are dropped: they match no query and do not count toward the
     document length. *)
  val addDoc : index -> int -> string list -> index

  (* Number of documents in the corpus. *)
  val numDocs : index -> int

  (* `docLength idx docid` is the token count of `docid` (0 if absent). *)
  val docLength : index -> int -> int

  (* Mean document length over the corpus (0.0 for an empty corpus). *)
  val avgDocLength : index -> real

  (* `docFreq idx term` is n(t): the number of documents containing `term`. *)
  val docFreq : index -> string -> int

  (* `idf idx term` is the BM25 inverse-document-frequency weight of `term`
     (see the module comment). It is monotonically *decreasing* in `docFreq`. *)
  val idf : index -> string -> real

  (* `score idx params terms` ranks the corpus against the query `terms` and
     returns `(docid, score)` pairs sorted by score descending, ties broken by
     ascending docid. Documents with no matched term are omitted. *)
  val score : index -> params -> string list -> (int * real) list
end
