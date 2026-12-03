"
I am a layering phase of `LmSugiyamaLayout`, its default before `LmNetworkSimplexLayerer`: I start from the layers of `LmLongestPathLayerer`, then move nodes to shorten edges. A node with more successors than predecessors moves down as close to its successors as their minimum lengths allow; a node with more predecessors moves up as close to its predecessors. Fewer crossed layers mean fewer dummy vertices, so fewer bends and less width.

```
   longest path              short edges
   layer 1  a    s           layer 1  a
   layer 2  b                layer 2  b
   layer 3  c                layer 3  c    s     s has more successors than
   layer 4  d <- s           layer 4  d <- s     predecessors: it moves down
                                                  next to its successor d
```

## Examples

```
LmShortEdgesLayerer exampleComparedToLongestPath
```

## Design Rationale

- Longest path puts every source on the first layer, far from what it points to; moving nodes one at a time toward the side with more edges fixes that, keeping the simplicity and determinism of the longest path start.
- I am a local search: each move shortens the total length of the edges, so I always stop, but I may stop above the optimum that `LmNetworkSimplexLayerer` reaches (on two of thirty random graphs of six nodes), and I ignore the weights of edges. On the graphs of the image my edges are longer, with more crossings and bends.
- Edges keep pointing down: a node never moves past its closest predecessor or successor. Ties keep the current layer.

## Usage

`LmSugiyamaLayout class>>instanceShortEdgesLayering` installs me; the layout sends me `layersOf:connections:` with acyclic connections, once per connected component. I am stateless.

## Invariants and Assumptions

- Layers start at 1 and every connection goes down by at least its minimum length.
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
LmShortEdgesLayerer >> bestLayerOf: aNode in: aDictionary predecessors: somePredecessorLinks successors: someSuccessorLinks [
	"Answer the layer giving the edges of aNode the shortest total length, keeping them pointing down and as long as their minimum length; each link is (neighbor -> minimum length). The side with more edges wins, ties keep the current layer."

	someSuccessorLinks size > somePredecessorLinks size ifTrue: [
		^ someSuccessorLinks inject: Float infinity into: [ :min :each | min min: (aDictionary at: each key) - each value ] ].
	somePredecessorLinks size > someSuccessorLinks size ifTrue: [
		^ somePredecessorLinks inject: 0 into: [ :max :each | max max: (aDictionary at: each key) + each value ] ].
	^ aDictionary at: aNode
]

{ #category : 'layering' }
LmShortEdgesLayerer >> layersOf: aLevel connections: aCollection [
	"Start from the longest path layers, then shorten edges: a node with more successors than predecessors moves down as close to its successors as their minimum lengths allow, a node with more predecessors moves up as close to its predecessors. Each move shortens the total length of the edges, so the passes end."

	| layers predecessors successors moved |
	layers := super layersOf: aLevel connections: aCollection.
	predecessors := self
		                adjacencyOf: aLevel
		                from: aCollection
		                using: [ :each | each value -> (each key -> (aLevel minimumLengthBetween: each key and: each value)) ].
	successors := self
		              adjacencyOf: aLevel
		              from: aCollection
		              using: [ :each | each key -> (each value -> (aLevel minimumLengthBetween: each key and: each value)) ].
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
