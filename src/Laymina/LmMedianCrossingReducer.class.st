"
I am the default crossing reduction phase of `LmSugiyamaLayout`, the one dot uses (Gansner et al.): once the nodes are in layers, the only freedom left is the order inside each layer, and I choose orders with few edge crossings. Each sweep sorts every layer by the **weighted median** position of the neighbors of its vertices in the layer above, then in the layer below, and after each direction **transposes** neighbors that cross less the other way round. I keep the best order met.

Two edges between the same two layers cross when their ends are in opposite orders. Finding the order with the fewest crossings is NP-hard, even for two layers, so I use heuristics.

**Median, not mean.** A mean is pulled by a far neighbor; a median follows where most of the edges go:

```
layer above:   1  2  3  4  5  6  7  8  9  10
vertex p: neighbors at 1, 2, 3, 10   mean 4   weighted median 2.125
vertex q: neighbor  at 4             mean 4   median 4
```

The means tie, and p may stay right of q, where three of its four edges cross the edge of q; the median puts p left, where its edges go. With an even number of neighbors, the two middle positions are weighted by how spread the positions beyond each are, so the median leans toward the side where neighbors are closer: (2 * 7 + 3 * 1) / (1 + 7) = 2.125. Between two layers, the median order has at most three times the fewest possible crossings.

**Transpose.** Sorting a layer looks at one side only, above on the way down, below on the way up. Transpose then swaps two neighbors u and v of a layer when their edges cross less as v u, counting the layers above and below together. Only the edges of u and v change, so the test is local and cheap; it fixes what sorting by one side misses.

## Examples

```
LmMedianCrossingReducer exampleUncrossing.
LmSugiyamaLayout exampleCrossingReducers
```

## Design Rationale

- **The default, on measures.** With the other phases unchanged and measured with `LmLayoutMetrics`, I give fewer crossings than `LmBarycenterCrossingReducer` on ten of fourteen graphs of the image (the three samples of `LmSugiyamaLayout` and eleven package reference graphs): the 400 Bloc classes go from 4165 to 2307 crossings, Toplo from 1805 to 1094, Microdown from 65 to 19. On two small graphs I do slightly worse (Roassal 0 to 2, Spec2-Adapters-Morphic 15 to 17). Bends hardly change; edge length goes either way. I take two to four times longer (327 ms instead of 123 for the 400 classes, 118 instead of 30 for Spec2-Core).
- **Heavy edges count more.** Each neighbor counts as many times as the weight of its edge (`LmLayering>>weightBetween:and:`), so a vertex lines up under its heavy edges; an edge of weight 0 does not count.
- **A vertex without neighbor on the side looked at keeps its place**, as in dot; the other vertices share the remaining places. Ties keep the current order, so the same layering always gives the same result.
- Transpose never swaps two vertices the layering keeps in order (`LmLayering>>keepsOrderOf:and:`).
- Transpose swaps only when it strictly lowers the crossings, so it ends; it only visits again the layers next to a change.
- I keep the best order met, so I never answer more crossings than I was given.
- dot also tries two initial orders and handles flat edges and clusters; these are not done (flat edges and clusters need other parts of `LmSugiyamaLayout` first).

## Usage

`LmSugiyamaLayout` holds me (`initialize`) and sends `reduce:sweeps:`, which reorders the layers of an `LmLayering` in place. I am stateless, so one instance can serve many layouts.

## Implementation Notes

- A sweep is one pass down and one pass up, as for `LmBarycenterCrossingReducer`, so `sweeps` means the same for both.
- Transposing dominates my cost: each swap test is proportional to the product of the degrees of the two vertices. `crossingBalanceOf:and:positions:` counts both orders in one pass.
- A pair is tested again only when one of its vertices is dirty: it moved, or one of its neighbors in the layer above or below moved (`markMoved:inLayer:of:dirty:`, one set per layer). Other pairs were already tested with the same places around them, so skipping them gives the same orders as testing every pair, with a fraction of the tests (2000 nodes, 5000 edges: one transpose from 478 to about 110 ms).
- The crossing count after each sweep comes from `LmLayering>>crossingCount`, about E log V per pair of layers.

References: E. Gansner, E. Koutsofios, S. North, K.-P. Vo, A technique for drawing directed graphs, 1993 (weighted median, transpose); P. Eades, N. Wormald, Edge crossings in drawings of bipartite graphs, 1994 (the bound of the median).
"
Class {
	#name : 'LmMedianCrossingReducer',
	#superclass : 'Object',
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmMedianCrossingReducer class >> exampleUncrossing [
	"Inspect the crossing count of the layers of the Bloc package dependencies, in the order of the graph then after reduction."

	<example>
	| level mapping acyclic layering before |
	level := LmLevel childrenOf: LmLayout packagesSample graph.
	mapping := LmDepthFirstCycleRemover new acyclicConnectionsOf: level.
	acyclic := (level connections collect: [ :each | mapping at: each ] as: OrderedCollection) removeDuplicates.
	layering := LmLayering level: level layers: (LmShortEdgesLayerer new layersOf: level connections: acyclic) connections: acyclic.
	before := layering crossingCount.
	self instanceDefault reduce: layering sweeps: 8.
	^ (before -> layering crossingCount) inspect
]

{ #category : 'instances' }
LmMedianCrossingReducer class >> instanceDefault [

	<sampleInstance>
	^ self new
]

{ #category : 'private - transposing' }
LmMedianCrossingReducer >> crossingBalanceOf: someNeighbors and: otherNeighbors positions: aDictionary [
	"Answer how many more pairs of edges cross with the edges to someNeighbors starting left of those to otherNeighbors than the other way round. A pair crosses in the first order when its neighbor in someNeighbors is right of the other one, in the second order when it is left of it."

	| otherPositions |
	(someNeighbors isEmpty or: [ otherNeighbors isEmpty ]) ifTrue: [ ^ 0 ].
	otherPositions := otherNeighbors collect: [ :each | aDictionary at: each ] as: Array.
	^ someNeighbors inject: 0 into: [ :sum :each |
		  | position |
		  position := aDictionary at: each.
		  otherPositions inject: sum into: [ :balance :otherPosition |
			  position > otherPosition
				  ifTrue: [ balance + 1 ]
				  ifFalse: [
					  position < otherPosition
						  ifTrue: [ balance - 1 ]
						  ifFalse: [ balance ] ] ] ]
]

{ #category : 'private - transposing' }
LmMedianCrossingReducer >> markMoved: aVertex inLayer: anIndex of: aLayering dirty: anArrayOfSets [
	"aVertex of layer anIndex changed place: it stays dirty in its layer, and the pairs of the layers above and below that hold one of its neighbors must be tested again."

	(anArrayOfSets at: anIndex) add: aVertex.
	anIndex > 1 ifTrue: [ (anArrayOfSets at: anIndex - 1) addAll: (aLayering predecessorsOf: aVertex) ].
	anIndex < anArrayOfSets size ifTrue: [ (anArrayOfSets at: anIndex + 1) addAll: (aLayering successorsOf: aVertex) ]
]

{ #category : 'private - sorting' }
LmMedianCrossingReducer >> mediansOf: aLayer in: aLayering positions: aDictionary using: aBlock [
	"Answer the weighted median of the positions (in aDictionary) of the neighbors answered by aBlock, for each vertex of aLayer that has neighbors of some weight; each neighbor counts as many times as the weight of its edge (LmLayering>>weightBetween:and:)."

	^ aLayer inject: IdentityDictionary new into: [ :medians :each |
		  | weighted |
		  weighted := Array streamContents: [ :stream |
			              (aBlock value: each) do: [ :neighbor |
				              stream next: (aLayering weightBetween: each and: neighbor) put: (aDictionary at: neighbor) ] ].
		  weighted ifNotEmpty: [ medians at: each put: (self weightedMedianOf: weighted sort) ].
		  medians ]
]

{ #category : 'private' }
LmMedianCrossingReducer >> ordersOf: aLayering [

	^ aLayering layers collect: [ :each | each copy ]
]

{ #category : 'private - sorting' }
LmMedianCrossingReducer >> positionsIn: aLayer [

	| positions |
	positions := IdentityDictionary new.
	aLayer doWithIndex: [ :each :index | positions at: each put: index ].
	^ positions
]

{ #category : 'reducing' }
LmMedianCrossingReducer >> reduce: aLayering sweeps: anInteger [
	"Reorder the layers of aLayering to reduce edge crossings. Each sweep sorts every layer by the weighted median position of its neighbors, downward then upward, and transposes neighbors after each direction. The best order met is kept."

	| best bestCount |
	best := self ordersOf: aLayering.
	bestCount := aLayering crossingCount.
	anInteger timesRepeat: [
		bestCount isZero ifTrue: [ ^ self restore: best in: aLayering ].
		self sweepDown: aLayering.
		self transpose: aLayering.
		self sweepUp: aLayering.
		self transpose: aLayering.
		aLayering crossingCount < bestCount ifTrue: [
			best := self ordersOf: aLayering.
			bestCount := aLayering crossingCount ] ].
	self restore: best in: aLayering
]

{ #category : 'private' }
LmMedianCrossingReducer >> restore: aCollectionOfLayers in: aLayering [

	aCollectionOfLayers doWithIndex: [ :each :index | aLayering layerAt: index put: each ]
]

{ #category : 'private - transposing' }
LmMedianCrossingReducer >> shouldSwap: aVertex and: itsRightNeighbor in: aLayering positions: aDictionary [
	"Answer whether aVertex and itsRightNeighbor may change places and their edges cross less when they do."

	^ (aLayering keepsOrderOf: aVertex and: itsRightNeighbor) not and: [
		  self
			  swapLowersCrossingsOf: aVertex
			  and: itsRightNeighbor
			  in: aLayering
			  positions: aDictionary ]
]

{ #category : 'private - sorting' }
LmMedianCrossingReducer >> sort: anIndex of: aLayering byNeighborsIn: aNeighborIndex using: aBlock [
	"Sort layer anIndex by the weighted median position of the neighbors (answered by aBlock) each vertex has in layer aNeighborIndex. A vertex without neighbor of some weight there keeps its place; the others share the remaining places, ties keeping the current order."

	| layer order medians sorted |
	layer := (aLayering layers at: anIndex) asArray.
	order := self positionsIn: layer.
	medians := self
		           mediansOf: layer
		           in: aLayering
		           positions: (self positionsIn: (aLayering layers at: aNeighborIndex))
		           using: aBlock.
	sorted := ((layer select: [ :each | medians includesKey: each ]) sort: [ :a :b |
		           (medians at: a) < (medians at: b) or: [ (medians at: a) = (medians at: b) and: [ (order at: a) <= (order at: b) ] ] ])
		          readStream.
	aLayering layerAt: anIndex put: (layer collect: [ :each |
		 (medians includesKey: each)
			 ifTrue: [ sorted next ]
			 ifFalse: [ each ] ])
]

{ #category : 'private - transposing' }
LmMedianCrossingReducer >> swap: anIndex in: aLayer positions: aDictionary [
	"Swap the vertices at anIndex and anIndex + 1 of aLayer, an Array, and their positions in aDictionary."

	aLayer swap: anIndex with: anIndex + 1.
	aDictionary
		at: (aLayer at: anIndex) put: anIndex;
		at: (aLayer at: anIndex + 1) put: anIndex + 1
]

{ #category : 'private - transposing' }
LmMedianCrossingReducer >> swapLowersCrossingsOf: aVertex and: itsRightNeighbor in: aLayering positions: aDictionary [
	"Answer whether the edges of aVertex and itsRightNeighbor, in the layers above and below, cross less when they change places."

	| balance |
	balance := (self
		            crossingBalanceOf: (aLayering predecessorsOf: aVertex)
		            and: (aLayering predecessorsOf: itsRightNeighbor)
		            positions: aDictionary)
	           +
	           (self
		            crossingBalanceOf: (aLayering successorsOf: aVertex)
		            and: (aLayering successorsOf: itsRightNeighbor)
		            positions: aDictionary).
	^ balance > 0
]

{ #category : 'private - sorting' }
LmMedianCrossingReducer >> sweepDown: aLayering [

	2 to: aLayering layers size do: [ :each |
		self
			sort: each
			of: aLayering
			byNeighborsIn: each - 1
			using: [ :vertex | aLayering predecessorsOf: vertex ] ]
]

{ #category : 'private - sorting' }
LmMedianCrossingReducer >> sweepUp: aLayering [

	aLayering layers size - 1 to: 1 by: -1 do: [ :each |
		self
			sort: each
			of: aLayering
			byNeighborsIn: each + 1
			using: [ :vertex | aLayering successorsOf: vertex ] ]
]

{ #category : 'private - transposing' }
LmMedianCrossingReducer >> transpose: aLayering [
	"Swap neighbors of a layer as long as a swap lowers the crossings of their edges with the layers above and below. A swap only changes the crossings around its layer, so only the layers next to a change are visited again (as dot does), and in them only the pairs with a vertex whose place or whose neighbors' places changed (dirty, one set per layer). Each swap lowers the crossing count, so this ends."

	| positions dirty candidates |
	positions := IdentityDictionary new.
	aLayering layers do: [ :each | positions addAll: (self positionsIn: each) ].
	dirty := aLayering layers collect: [ :each | IdentitySet withAll: each ] as: Array.
	candidates := (1 to: aLayering layers size) asOrderedCollection.
	[ candidates isEmpty ] whileFalse: [
		| index |
		index := candidates removeFirst.
		(self
			 transposeLayer: index
			 of: aLayering
			 positions: positions
			 dirty: dirty) ifTrue: [
				index - 1 to: index + 1 do: [ :each |
					((each between: 1 and: aLayering layers size) and: [ (candidates includes: each) not ]) ifTrue: [ candidates add: each ] ] ] ]
]

{ #category : 'private - transposing' }
LmMedianCrossingReducer >> transposeLayer: anIndex of: aLayering positions: aDictionary dirty: anArrayOfSets [
	"Swap each two neighbors of layer anIndex, one of them dirty (in the set of anArrayOfSets for this layer), that shouldSwap:and:in:positions:, keeping aDictionary (vertex -> position in its layer) up to date. A pair with no dirty vertex was already tested with the same places around it, so it is skipped. Afterwards, the dirty vertices of the layer are the swapped ones, and the neighbors of the swapped vertices are dirty in their layers. Answer whether anything was swapped."

	| dirty layer |
	dirty := anArrayOfSets at: anIndex.
	dirty ifEmpty: [ ^ false ].
	anArrayOfSets at: anIndex put: IdentitySet new.
	layer := (aLayering layers at: anIndex) asArray.
	1 to: layer size - 1 do: [ :index |
		| left right |
		left := layer at: index.
		right := layer at: index + 1.
		(((dirty includes: left) or: [ dirty includes: right ]) and: [
			 self
				 shouldSwap: left
				 and: right
				 in: aLayering
				 positions: aDictionary ]) ifTrue: [
				self swap: index in: layer positions: aDictionary.
				dirty
					add: left;
					add: right.
				self
					markMoved: left
					inLayer: anIndex
					of: aLayering
					dirty: anArrayOfSets.
				self
					markMoved: right
					inLayer: anIndex
					of: aLayering
					dirty: anArrayOfSets ] ].
	(anArrayOfSets at: anIndex) ifEmpty: [ ^ false ].
	aLayering layerAt: anIndex put: layer.
	^ true
]

{ #category : 'private - sorting' }
LmMedianCrossingReducer >> weightedMedianOf: aSortedCollectionOfPositions [
	"Answer the median of the positions; for an even number, the two middle positions are weighted by how spread the positions beyond each are, so that the median leans toward the side where they are closer (Gansner et al.)."

	| size low high left right |
	size := aSortedCollectionOfPositions size.
	size odd ifTrue: [ ^ aSortedCollectionOfPositions at: size // 2 + 1 ].
	low := aSortedCollectionOfPositions at: size // 2.
	high := aSortedCollectionOfPositions at: size // 2 + 1.
	left := low - aSortedCollectionOfPositions first.
	right := aSortedCollectionOfPositions last - high.
	left + right = 0 ifTrue: [ ^ low + high / 2.0 ].
	^ low * right + (high * left) / (left + right) asFloat
]
