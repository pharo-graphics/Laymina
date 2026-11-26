"
I am a layering phase of `LmSugiyamaLayout`, its default one: I start from the layers of `LmLongestPathLayerer`, then move nodes to shorten edges. A node with more successors than predecessors moves down next to its closest successor; a node with more predecessors moves up next to its closest predecessor. Fewer crossed layers mean fewer dummy vertices, so fewer bends and less width.

## Examples

```
LmShortEdgesLayerer exampleComparedToLongestPath
```

## Design Rationale

- Longest path puts every source on the first layer, far from what it points to; moving nodes one at a time toward the side with more edges fixes that, keeping the simplicity and determinism of the longest path start.
- I am a local search: each move shortens the total length of the edges, so I always stop, but I may stop above the optimum that network simplex (as used by dot) reaches. Network simplex can replace me as another layerer.
- Edges keep pointing down: a node never moves past its closest predecessor or successor. Ties keep the current layer.

## Usage

`LmSugiyamaLayout>>initialize` creates me; the layout sends me `layersOf:connections:` with acyclic connections, once per connected component. I am stateless.

## Invariants and Assumptions

- Layers start at 1 and every connection goes from a lower to a higher layer.
"
Class {
	#name : 'LmShortEdgesLayerer',
	#superclass : 'LmLongestPathLayerer',
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmShortEdgesLayerer class >> exampleComparedToLongestPath [
	"Inspect, for each Collections package of the image, its layer with longest path and with short edges (as a point): packages using few packages move down next to them. Cycles between packages are broken first, as LmSugiyamaLayout does."

	<example>
	| graph packages level acyclic longest short |
	packages := (PackageOrganizer default packages select: [ :each | each name beginsWith: 'Collections' ]) asSortedCollection: [ :a :b |
		            a name <= b name ].
	graph := LmGraph new.
	graph nodes: (packages collect: [ :each | each name ]) extent: [ :each | 80 @ 14 ].
	graph edgesToAll: [ :packageName |
		((packageName asPackage methods flatCollect: [ :each | each referencedClasses ]) collect: [ :each | each package name ] as: Set)
			asSortedCollection ].
	level := LmLevel childrenOf: graph.
	acyclic := (LmDepthFirstCycleRemover new acyclicConnectionsOf: level) values asOrderedCollection removeDuplicates.
	longest := LmLongestPathLayerer new layersOf: level connections: acyclic.
	short := self instanceDefault layersOf: level connections: acyclic.
	^ (level nodes collect: [ :each | each model -> ((longest at: each) @ (short at: each)) ]) inspect
]

{ #category : 'private' }
LmShortEdgesLayerer >> bestLayerOf: aNode in: aDictionary predecessors: aPredecessorCollection successors: aSuccessorCollection [
	"Answer the layer giving the edges of aNode the shortest total length, keeping them pointing down: the side with more edges wins, ties keep the current layer."

	aSuccessorCollection size > aPredecessorCollection size ifTrue: [
		^ (aSuccessorCollection inject: Float infinity into: [ :min :each | min min: (aDictionary at: each) ]) - 1 ].
	aPredecessorCollection size > aSuccessorCollection size ifTrue: [
		^ (aPredecessorCollection inject: 0 into: [ :max :each | max max: (aDictionary at: each) ]) + 1 ].
	^ aDictionary at: aNode
]

{ #category : 'layering' }
LmShortEdgesLayerer >> layersOf: aLevel connections: aCollection [
	"Start from the longest path layers, then shorten edges: a node with more successors than predecessors moves down next to its closest successor, a node with more predecessors moves up next to its closest predecessor. Each move shortens the total length of the edges, so the passes end."

	| layers predecessors successors moved |
	layers := super layersOf: aLevel connections: aCollection.
	predecessors := self adjacencyOf: aLevel from: aCollection using: [ :each | each value -> each key ].
	successors := self adjacencyOf: aLevel from: aCollection using: [ :each | each ].
	[
		moved := false.
		aLevel nodes do: [ :each |
			| target |
			target := self
				          bestLayerOf: each
				          in: layers
				          predecessors: (predecessors at: each)
				          successors: (successors at: each).
			target = (layers at: each) ifFalse: [
				layers at: each put: target.
				moved := true ] ].
		moved ] whileTrue.
	^ self normalize: layers
]

{ #category : 'private' }
LmShortEdgesLayerer >> normalize: aDictionary [
	"Shift the layers of aDictionary so that the first one is 1."

	| shift |
	aDictionary isEmpty ifTrue: [ ^ aDictionary ].
	shift := (aDictionary inject: aDictionary anyOne into: [ :min :each | min min: each ]) - 1.
	aDictionary keysAndValuesDo: [ :node :layer | aDictionary at: node put: layer - shift ].
	^ aDictionary
]
