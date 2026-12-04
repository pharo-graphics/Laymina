"
I am a crossing reduction phase of `LmSugiyamaLayout`, the classic one of Sugiyama, Tagawa and Toda: once the nodes are in layers, I reorder each layer so that edges cross less. Each sweep sorts every layer by the **mean** position (barycenter) of the neighbors of its vertices in the layer above, then in the layer below; I keep the order with the fewest crossings met. `LmMedianCrossingReducer` is the default; choose me with `crossingReducer:` (`LmSugiyamaLayout class>>instanceBarycenter`) when speed matters more than crossings.

```
   layer above:   1    2    3            layer above:   1    2    3
                  |  \/ \  /       ->                   |    |   / |
   layer:         [u]  [v] [w]           layer:        [v]  [u] [w]
   keys (mean position above): u (1+3)/2 = 2, v 1.5, w 3: sorted v u w
```

## Examples

```
LmBarycenterCrossingReducer exampleUncrossing.
LmSugiyamaLayout exampleCrossingReducers
```

## Design Rationale

- **Cheap and simple.** Sorting by the mean costs a sort per layer and per direction, and gives good orders on most graphs.
- **Pulled by far neighbors.** A vertex with most of its neighbors on the left and one far right gets a mean in the middle, and may be put among vertices it then crosses. A sweep only looks at one side at a time, so it also misses swaps that pay off when both sides are counted. `LmMedianCrossingReducer` addresses both (median, transpose).
- **Measured against the median.** With the other phases unchanged, I give more crossings than `LmMedianCrossingReducer` on ten of fourteen graphs of the image (the 400 Bloc classes that referenced each other, then the large sample: 4165 against 2307), fewer on two small ones (Roassal: 0 against 2), and I am two to four times faster (123 ms against 327 there).
- Keeping the best order met guards against sweeps that make things worse, so I never answer more crossings than I was given.
- **Deterministic.** A vertex without neighbor on the side looked at keeps its own position as key, and ties keep the current order: the same layering always gives the same result.

## Usage

`LmSugiyamaLayout` sends me `reduce:sweeps:`, which reorders the layers of an `LmLayering` in place; a sweep is a pass down then a pass up. I am stateless, so one instance can serve many layouts.

## Implementation Notes

- Means are computed on positions in the neighbor layer; a vertex without neighbor uses its own position, so it tends to stay but may be moved by others.
- The crossing count after each sweep comes from `LmLayering>>crossingCount`.

Reference: K. Sugiyama, S. Tagawa, M. Toda, Methods for visual understanding of hierarchical system structures, 1981.
"
Class {
	#name : 'LmBarycenterCrossingReducer',
	#superclass : 'Object',
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmBarycenterCrossingReducer class >> exampleUncrossing [
	"Inspect the crossing count of two crossing edges before and after reduction: 1 then 0."

	<example>
	| graph level layering before |
	graph := LmGraph new.
	graph nodes: #( #a1 #a2 #b1 #b2 ) extent: [ :each | 20 @ 10 ].
	graph addEdgeFromModel: #a1 toModel: #b2.
	graph addEdgeFromModel: #a2 toModel: #b1.
	level := LmLevel childrenOf: graph.
	layering := LmLayering
		            level: level
		            layers: (LmLongestPathLayerer new layersOf: level connections: level connections)
		            connections: level connections.
	before := layering crossingCount.
	self instanceDefault reduce: layering sweeps: 4.
	^ (before -> layering crossingCount) inspect
]

{ #category : 'instances' }
LmBarycenterCrossingReducer class >> instanceDefault [

	<sampleInstance>
	^ self new
]

{ #category : 'reducing' }
LmBarycenterCrossingReducer >> reduce: aLayering sweeps: anInteger [
	"Reorder the layers of aLayering to reduce edge crossings: each sweep sorts every layer by the mean position of its neighbors, downward then upward. The best order met is kept."

	| best bestCount |
	best := aLayering layers collect: [ :each | each copy ].
	bestCount := aLayering crossingCount.
	anInteger timesRepeat: [
		bestCount isZero ifTrue: [ ^ self restore: best in: aLayering ].
		2 to: aLayering layers size do: [ :each |
			self
				sort: each
				of: aLayering
				byNeighborsIn: each - 1
				using: [ :vertex | aLayering predecessorsOf: vertex ] ].
		aLayering layers size - 1 to: 1 by: -1 do: [ :each |
			self
				sort: each
				of: aLayering
				byNeighborsIn: each + 1
				using: [ :vertex | aLayering successorsOf: vertex ] ].
		aLayering crossingCount < bestCount ifTrue: [
			best := aLayering layers collect: [ :each | each copy ].
			bestCount := aLayering crossingCount ] ].
	self restore: best in: aLayering
]

{ #category : 'private' }
LmBarycenterCrossingReducer >> restore: aCollectionOfLayers in: aLayering [

	aCollectionOfLayers doWithIndex: [ :each :index | aLayering layerAt: index put: each ]
]

{ #category : 'private' }
LmBarycenterCrossingReducer >> sort: anIndex of: aLayering byNeighborsIn: aNeighborIndex using: aBlock [
	"Sort layer anIndex by the mean position of the neighbors (answered by aBlock) each vertex has in layer aNeighborIndex. A vertex without neighbor keeps its own position as key; ties keep the current order."

	| positions layer keys order |
	positions := IdentityDictionary new.
	(aLayering layers at: aNeighborIndex) doWithIndex: [ :each :index | positions at: each put: index ].
	layer := aLayering layers at: anIndex.
	keys := IdentityDictionary new.
	order := IdentityDictionary new.
	layer doWithIndex: [ :each :index |
		| neighbors |
		neighbors := aBlock value: each.
		order at: each put: index.
		keys at: each put: (neighbors
			 ifEmpty: [ index ]
			 ifNotEmpty: [ (neighbors inject: 0 into: [ :sum :neighbor | sum + (positions at: neighbor) ]) / neighbors size ]) ].
	aLayering layerAt: anIndex put: (layer asArray sort: [ :a :b |
		 (keys at: a) < (keys at: b) or: [ (keys at: a) = (keys at: b) and: [ (order at: a) <= (order at: b) ] ] ])
]
