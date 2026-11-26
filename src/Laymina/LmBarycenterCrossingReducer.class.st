"
I am the crossing reduction phase of `LmSugiyamaLayout`: each sweep sorts every layer by the mean position of the neighbors of its vertices in the layer above, then in the layer below; I keep the order with the fewest crossings met.

## Examples

```
LmBarycenterCrossingReducer exampleUncrossing
```

## Design Rationale

- The barycenter heuristic is the classic, cheap choice; keeping the best order guards against sweeps that make things worse. Ties keep the current order, so results are deterministic.

## Usage

`LmSugiyamaLayout` holds me and sends `reduce:sweeps:`, which reorders the layers of an `LmLayering` in place. I am stateless.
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
