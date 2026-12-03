"
I place the vertices of an `LmLayering` in one of the four directions of `LmBrandesKoepfCoordinateAssigner` (see its comment for the method): aligning each vertex with its neighbors above or below, and packing blocks to the left or to the right. `xs` answers the x of each vertex.

```
   one of four runs: (up | down) x (left | right)
   1. align each vertex with a median neighbor above (or below)
      into vertical blocks         a       a
                                   |       |
                                   b   ->  b      (a block: a, b, c)
                                    \      |
                                     c     c
   2. pack the blocks to the left (or right), nodeGap apart
```

## Examples

```
LmBrandesKoepfRun exampleDownwardLeftToRight
```

## Design Rationale

- **One computation, four directions.** I always align with the neighbors in the previous layer and pack to the left, on transformed layers: in reverse order to align with neighbors below, each reversed to pack right; x are then negated. So the algorithm is written once.
- I keep the state of one computation (positions, marked segments, the root and next vertex of each block), hence a run object rather than method temporaries passed around.

## Usage

`LmBrandesKoepfCoordinateAssigner>>centersOf:nodeGap:layerGap:` creates four of me with `on:gap:downward:leftToRight:` and sends `xs` to each, once.

## Implementation Notes

- `markConflicts` is algorithm 1 of Brandes and Koepf: between two vertices ending an inner segment, every segment whose upper end lies outside the span of the two inner segments crosses one of them and is marked.
- `alignVertically` is algorithm 2: a vertex takes its left median neighbor above, or the right one with an even number of neighbors, when the segment is not marked and that neighbor is right of the last alignment of the layer. The medians are taken among the neighbors joined by a grouped segment when there are some (`alignmentCandidatesOf:`), so that the edges of a group of `LmSugiyamaLayout` are straight. `roots` maps a vertex to the top of its block, `aligns` to the next vertex down, the bottom one back to the root.
- `compact` places blocks on a graph of blocks (see `LmBrandesKoepfCoordinateAssigner`), in topological order, then pulls them right in reverse order.

## Invariants and Assumptions

- Every segment joins consecutive layers (dummies make it so), and a dummy has exactly one neighbor above and one below.
"
Class {
	#name : 'LmBrandesKoepfRun',
	#superclass : 'Object',
	#instVars : [
		'layering',
		'gap',
		'leftToRight',
		'layers',
		'upperNeighbors',
		'positions',
		'marked',
		'roots',
		'aligns'
	],
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmBrandesKoepfRun class >> exampleDownwardLeftToRight [
	"Inspect the x of each vertex in one of the four directions, before balancing."

	<example>
	^ self instanceDownwardLeftToRight xs inspect
]

{ #category : 'instances' }
LmBrandesKoepfRun class >> instanceDownwardLeftToRight [
	"A run on a layering with a long edge, aligning with neighbors above and packing to the left."

	<sampleInstance>
	^ self
		  on: LmLayering instanceWithLongEdge
		  gap: 20
		  downward: true
		  leftToRight: true
]

{ #category : 'instance creation' }
LmBrandesKoepfRun class >> on: aLayering gap: aGap downward: isDownward leftToRight: isLeftToRight [
	"Answer a run placing the vertices of aLayering in one of the four directions of Brandes and Koepf: aligning each vertex with its neighbors above (isDownward) or below, and packing blocks to the left (isLeftToRight) or to the right."

	^ self new
		  setLayering: aLayering
		  gap: aGap
		  downward: isDownward
		  leftToRight: isLeftToRight
]

{ #category : 'private - alignment' }
LmBrandesKoepfRun >> align: aVertex after: aPosition [
	"Align aVertex with its median neighbor above, or with the right one of its two medians when the left one cannot be taken, if that neighbor is right of aPosition, the position of the last alignment made in the layer above; the medians are taken among the grouped neighbors when aVertex has some (LmLayering>>isGrouped:with:). Answer the position of the last alignment."

	| neighbors size reached |
	neighbors := self alignmentCandidatesOf: aVertex.
	size := neighbors size.
	reached := aPosition.
	size isZero ifTrue: [ ^ reached ].
	size + 1 // 2 to: size + 2 // 2 do: [ :median |
		| upper |
		upper := neighbors at: median.
		((aligns at: aVertex) == aVertex and: [ (self isMarked: upper to: aVertex) not and: [ reached < (positions at: upper) ] ])
			ifTrue: [
				aligns at: upper put: aVertex.
				roots at: aVertex put: (roots at: upper).
				aligns at: aVertex put: (roots at: aVertex).
				reached := positions at: upper ] ].
	^ reached
]

{ #category : 'private - alignment' }
LmBrandesKoepfRun >> alignVertically [
	"Align each vertex with a median neighbor above, unless the segment is marked or crosses an alignment already made in its layer: aligned vertices form blocks, each with a root, its topmost vertex (algorithm 2 of Brandes and Koepf)."

	layers do: [ :layer |
		layer do: [ :each |
			roots at: each put: each.
			aligns at: each put: each ] ].
	layers do: [ :layer |
		| reached |
		reached := 0.
		layer do: [ :vertex | reached := self align: vertex after: reached ] ]
]

{ #category : 'private - alignment' }
LmBrandesKoepfRun >> alignmentCandidatesOf: aVertex [
	"Answer the neighbors above aVertex it may be aligned with, in their order: those joined to it by a grouped segment if any, all of them otherwise."

	| neighbors grouped |
	neighbors := self upperNeighborsOf: aVertex.
	grouped := neighbors select: [ :each | layering isGrouped: each with: aVertex ].
	^ grouped ifEmpty: [ neighbors ]
]

{ #category : 'private - compaction' }
LmBrandesKoepfRun >> at: aBlock at: anotherBlock atLeast: aNumber in: aDictionary [

	| distances |
	distances := aDictionary at: aBlock.
	distances at: anotherBlock put: ((distances at: anotherBlock ifAbsent: [ 0 ]) max: aNumber)
]

{ #category : 'private - compaction' }
LmBrandesKoepfRun >> buildBlockGraphInto: successors and: predecessors [
	"For each two neighbors of a layer, join the block of the left one to the block of the right one, at least their separation apart."

	self vertices do: [ :each |
		successors at: (roots at: each) ifAbsentPut: [ IdentityDictionary new ].
		predecessors at: (roots at: each) ifAbsentPut: [ IdentityDictionary new ] ].
	layers do: [ :layer |
		layer overlappingPairsDo: [ :left :right |
			| separation |
			separation := self separationBetween: left and: right.
			self
				at: (roots at: left)
				at: (roots at: right)
				atLeast: separation
				in: successors.
			self
				at: (roots at: right)
				at: (roots at: left)
				atLeast: separation
				in: predecessors ] ]
]

{ #category : 'private - compaction' }
LmBrandesKoepfRun >> compact [
	"Place the blocks as far left as the gaps allow, then move each to the right as far as the blocks on its right allow, on a graph of blocks (as dagre does). Answer the x of every vertex: the x of its block."

	| successors predecessors order xs |
	successors := IdentityDictionary new.
	predecessors := IdentityDictionary new.
	self buildBlockGraphInto: successors and: predecessors.
	order := self topologicalOrderOf: successors predecessors: predecessors.
	xs := IdentityDictionary new.
	order do: [ :block | xs at: block put: (self leftmostOf: block after: (predecessors at: block) in: xs) ].
	order reverseDo: [ :block | xs at: block put: (self rightmostOf: block before: (successors at: block) in: xs) ].
	^ self vertices inject: IdentityDictionary new into: [ :result :each |
		  result
			  at: each put: (xs at: (roots at: each));
			  yourself ]
]

{ #category : 'private - conflicts' }
LmBrandesKoepfRun >> isInner: aVertex [
	"Answer whether aVertex ends an inner segment: it is a dummy vertex, and so is its neighbor above."

	^ aVertex isDummyVertex and: [ (self upperNeighborsOf: aVertex) anySatisfy: [ :each | each isDummyVertex ] ]
]

{ #category : 'private - conflicts' }
LmBrandesKoepfRun >> isMarked: anUpperVertex to: aLowerVertex [

	^ (marked at: aLowerVertex ifAbsent: [ ^ false ]) includes: anUpperVertex
]

{ #category : 'initialization' }
LmBrandesKoepfRun >> layersOf: aLayering downward: isDownward leftToRight: isLeftToRight [

	| result |
	result := aLayering layers collect: [ :each |
		          isLeftToRight
			          ifTrue: [ each asArray ]
			          ifFalse: [ each asArray reversed ] ].
	^ isDownward
		  ifTrue: [ result ]
		  ifFalse: [ result reversed ]
]

{ #category : 'private - compaction' }
LmBrandesKoepfRun >> leftmostOf: aBlock after: someLeftBlocks in: xs [
	"Answer the smallest x of aBlock keeping its distances to the blocks on its left (0 without any)."

	^ someLeftBlocks associations inject: 0 into: [ :max :each | max max: (xs at: each key) + each value ]
]

{ #category : 'private - conflicts' }
LmBrandesKoepfRun >> mark: anUpperVertex to: aLowerVertex [

	(marked at: aLowerVertex ifAbsentPut: [ IdentitySet new ]) add: anUpperVertex
]

{ #category : 'private - conflicts' }
LmBrandesKoepfRun >> markConflicts [
	"Mark the segments crossing an inner segment (between two dummies), so that alignment ignores them: long edges win (type 1 conflicts, algorithm 1 of Brandes and Koepf)."

	2 to: layers size - 2 do: [ :index | self markConflictsBetween: (layers at: index) and: (layers at: index + 1) ]
]

{ #category : 'private - conflicts' }
LmBrandesKoepfRun >> markConflictsBetween: anUpperLayer and: aLowerLayer [
	"Scan aLowerLayer; between two vertices ending an inner segment, at upper positions k0 and k1, every segment whose upper end is outside k0 .. k1 crosses one of them."

	| k0 scanned |
	k0 := 0.
	scanned := 1.
	aLowerLayer doWithIndex: [ :vertex :index |
		| inner |
		inner := self isInner: vertex.
		(inner or: [ index = aLowerLayer size ]) ifTrue: [
			| k1 |
			k1 := inner
				      ifTrue: [ positions at: (self upperNeighborsOf: vertex) first ]
				      ifFalse: [ anUpperLayer size ].
			(aLowerLayer copyFrom: scanned to: index) do: [ :lower |
				(self upperNeighborsOf: lower) do: [ :upper |
					((positions at: upper) between: k0 and: k1) ifFalse: [ self mark: upper to: lower ] ] ].
			scanned := index + 1.
			k0 := k1 ] ]
]

{ #category : 'private - compaction' }
LmBrandesKoepfRun >> rightmostOf: aBlock before: someRightBlocks in: xs [
	"Answer the largest x of aBlock keeping its distances to the blocks on its right, never left of its current x; a block without any stays."

	someRightBlocks ifEmpty: [ ^ xs at: aBlock ].
	^ (xs at: aBlock) max:
		  (someRightBlocks associations inject: Float infinity into: [ :min :each | min min: (xs at: each key) - each value ])
]

{ #category : 'private - compaction' }
LmBrandesKoepfRun >> separationBetween: aVertex and: anotherVertex [
	"Answer the smallest distance between the centers of two neighbors of a layer, as the layering counts it (node and edge gaps)."

	^ layering separationBetween: aVertex and: anotherVertex nodeGap: gap
]

{ #category : 'initialization' }
LmBrandesKoepfRun >> setLayering: aLayering gap: aGap downward: isDownward leftToRight: isLeftToRight [
	"Every direction is computed as the downward, left to right one on transformed layers: reversed in order to go upward, each reversed to go right to left."

	layering := aLayering.
	gap := aGap.
	leftToRight := isLeftToRight.
	layers := self layersOf: aLayering downward: isDownward leftToRight: isLeftToRight.
	upperNeighbors := isDownward
		                  ifTrue: [ [ :vertex | aLayering predecessorsOf: vertex ] ]
		                  ifFalse: [ [ :vertex | aLayering successorsOf: vertex ] ].
	positions := IdentityDictionary new.
	layers do: [ :layer | layer doWithIndex: [ :each :index | positions at: each put: index ] ].
	marked := IdentityDictionary new.
	roots := IdentityDictionary new.
	aligns := IdentityDictionary new
]

{ #category : 'private - compaction' }
LmBrandesKoepfRun >> topologicalOrderOf: successors predecessors: predecessors [
	"Answer the blocks so that each comes after the blocks left of it, ties in the order blocks first appear in the layers."

	| remaining ready order |
	remaining := IdentityDictionary new.
	predecessors keysAndValuesDo: [ :block :lefts | remaining at: block put: lefts size ].
	ready := (self vertices select: [ :each | (roots at: each) == each and: [ (remaining at: each) = 0 ] ]) asOrderedCollection.
	order := OrderedCollection new.
	[ ready isEmpty ] whileFalse: [
		| block |
		block := ready removeFirst.
		order add: block.
		(successors at: block) keysDo: [ :each |
			remaining at: each put: (remaining at: each) - 1.
			(remaining at: each) = 0 ifTrue: [ ready add: each ] ] ].
	^ order
]

{ #category : 'private - conflicts' }
LmBrandesKoepfRun >> upperNeighborsOf: aVertex [
	"Answer the neighbors of aVertex in the layer before its own, in their order."

	^ (upperNeighbors value: aVertex) asArray sort: [ :a :b | (positions at: a) <= (positions at: b) ]
]

{ #category : 'private - compaction' }
LmBrandesKoepfRun >> vertices [
	"Answer all the vertices, layer by layer."

	^ layers flatCollect: [ :each | each ]
]

{ #category : 'running' }
LmBrandesKoepfRun >> xs [
	"Answer an IdentityDictionary mapping each vertex to the x of its center in this direction."

	| xs |
	self markConflicts.
	self alignVertically.
	xs := self compact.
	leftToRight ifFalse: [ xs keysAndValuesDo: [ :vertex :x | xs at: vertex put: x negated ] ].
	^ xs
]
