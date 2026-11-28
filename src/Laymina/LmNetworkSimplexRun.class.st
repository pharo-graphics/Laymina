"
I compute the layers of one connected part of a level for `LmNetworkSimplexLayerer` (see its comment for the method): starting from feasible layers, I build a tight spanning tree and exchange tree edges with a negative cut value until none is left, then put the first layer at 1 and balance. `run` changes the layers in place.

## Examples

```
LmNetworkSimplexRun exampleHangingNode
```

## Design Rationale

- I hold the state of one computation (the tree, its postorder numbering, the cut values), hence a run object rather than method temporaries passed around; the layerer stays stateless.

## Usage

`LmNetworkSimplexLayerer>>layersOf:connections:` creates me with `on:nodes:connections:layers:`, once per connected part, and sends `run` once.

## Implementation Notes

- `low` and `lim` number the tree in postorder from the first node: a node is below another when its lim lies in the low .. lim range of the other. `cutValueAbove:` computes the cut value of the tree edge above a node from those below it (as in dagre).
- `enteringEdgeFor:` takes, among the connections going into the part below the leaving edge (or out of it, depending on the direction of the edge), the one with the least slack.
- Each exchange recomputes the numbering, the cut values and the layers for the whole tree.

## Invariants and Assumptions

- The nodes I am given are connected by the connections, which are acyclic, and the layers I am given keep every minimum length.
"
Class {
	#name : 'LmNetworkSimplexRun',
	#superclass : 'Object',
	#instVars : [
		'level',
		'nodes',
		'edges',
		'layers',
		'incident',
		'treeEdges',
		'treeAdjacency',
		'parents',
		'low',
		'lim',
		'postorder',
		'cutValues',
		'counter'
	],
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmNetworkSimplexRun class >> exampleHangingNode [
	"Run on the chain with a hanging node and inspect the layer of each node."

	<example>
	^ (self instanceHangingNode
		   run;
		   layers) inspect
]

{ #category : 'instances' }
LmNetworkSimplexRun class >> instanceHangingNode [
	"A run on the longest path layers of a chain with a node hanging between its ends (see LmNetworkSimplexLayerer class>>hangingNodeGraph): x starts in layer 2, right below a."

	<sampleInstance>
	| level |
	level := LmLevel childrenOf: LmNetworkSimplexLayerer hangingNodeGraph.
	^ self
		  on: level
		  nodes: level nodes
		  connections: level connections
		  layers: (LmLongestPathLayerer new layersOf: level connections: level connections)
]

{ #category : 'instance creation' }
LmNetworkSimplexRun class >> on: aLevel nodes: aCollectionOfNodes connections: aCollectionOfConnections layers: aDictionary [
	"Answer a run improving the layers in aDictionary (feasible: every connection crosses at least its minimum length) of aCollectionOfNodes, connected through the acyclic connections of aCollectionOfConnections, with the weights and minimum lengths of aLevel."

	^ self new
		  setLevel: aLevel
		  nodes: aCollectionOfNodes
		  connections: aCollectionOfConnections
		  layers: aDictionary
]

{ #category : 'initialization' }
LmNetworkSimplexRun >> addIncident: aConnection [

	(incident at: aConnection key) add: aConnection.
	(incident at: aConnection value) add: aConnection
]

{ #category : 'private - finishing' }
LmNetworkSimplexRun >> balance [
	"A node whose incoming and outgoing connections weigh the same can go to any layer between its predecessors and its successors without changing the total length: move it to the one with the fewest nodes (as dot does)."

	| counts deepest |
	counts := Dictionary new.
	nodes do: [ :each | counts at: (layers at: each) put: (counts at: (layers at: each) ifAbsent: [ 0 ]) + 1 ].
	deepest := counts keys inject: 1 into: [ :max :each | max max: each ].
	nodes do: [ :node |
		(self incomingWeightOf: node) = (self outgoingWeightOf: node) ifTrue: [
			| best |
			best := layers at: node.
			(self highestLayerOf: node) to: ((self lowestLayerOf: node) min: deepest) do: [ :each |
			(counts at: each ifAbsent: [ 0 ]) < (counts at: best) ifTrue: [ best := each ] ].
			counts at: (layers at: node) put: (counts at: (layers at: node)) - 1.
			counts at: best put: (counts at: best ifAbsent: [ 0 ]) + 1.
			layers at: node put: best ] ]
]

{ #category : 'private - cut values' }
LmNetworkSimplexRun >> computeTree [
	"Number the tree in postorder from the first node (low and lim: a node is below another when its lim is in the low .. lim range of the other), then compute the cut value of every tree edge, children first."

	treeAdjacency := IdentityDictionary new.
	nodes do: [ :each | treeAdjacency at: each put: OrderedCollection new ].
	edges do: [ :each |
		(treeEdges includes: each) ifTrue: [
			(treeAdjacency at: each key) add: each.
			(treeAdjacency at: each value) add: each ] ].
	parents := IdentityDictionary new.
	low := IdentityDictionary new.
	lim := IdentityDictionary new.
	postorder := OrderedCollection new.
	counter := 1.
	self visit: nodes first.
	cutValues := IdentityDictionary new.
	postorder allButLast do: [ :each | cutValues at: (parents at: each) put: (self cutValueAbove: each) ]
]

{ #category : 'private - cut values' }
LmNetworkSimplexRun >> cutValueAbove: aChild [
	"Answer the cut value of the tree edge joining aChild to its parent: the weight of the connections going from the tail side of the cut to the head side, minus the weight of those going back. It is computed from the cut values of the tree edges below aChild."

	| parentEdge childIsTail cut |
	parentEdge := parents at: aChild.
	childIsTail := parentEdge key == aChild.
	cut := self weightOf: parentEdge.
	(incident at: aChild) do: [ :each |
		each == parentEdge ifFalse: [
			| pointsToHead weight |
			pointsToHead := each key == aChild = childIsTail.
			weight := self weightOf: each.
			cut := pointsToHead
				       ifTrue: [ cut + weight ]
				       ifFalse: [ cut - weight ].
			(treeEdges includes: each) ifTrue: [
				cut := pointsToHead
					       ifTrue: [ cut - (cutValues at: each) ]
					       ifFalse: [ cut + (cutValues at: each) ] ] ] ].
	^ cut
]

{ #category : 'private - exchanges' }
LmNetworkSimplexRun >> enteringEdgeFor: aTreeEdge [
	"Answer the connection with the least slack that crosses the cut of aTreeEdge in the opposite direction."

	| child flip |
	(lim at: aTreeEdge key) > (lim at: aTreeEdge value)
		ifTrue: [
			child := aTreeEdge value.
			flip := true ]
		ifFalse: [
			child := aTreeEdge key.
			flip := false ].
	^ (edges select: [ :each | flip = (self is: each key below: child) and: [ flip ~= (self is: each value below: child) ] ])
		  detectMin: [ :each | self slackOf: each ]
]

{ #category : 'private - exchanges' }
LmNetworkSimplexRun >> exchange: aLeavingEdge with: anEnteringEdge [

	treeEdges
		remove: aLeavingEdge;
		add: anEnteringEdge.
	self computeTree.
	self updateLayers
]

{ #category : 'private - exchanges' }
LmNetworkSimplexRun >> exchangeOnce [
	"Replace a tree edge with a negative cut value, if any, by the connection crossing its cut the other way with the least slack, and answer whether one was replaced."

	edges detect: [ :each | (treeEdges includes: each) and: [ (cutValues at: each) < 0 ] ] ifFound: [ :leaving |
		self exchange: leaving with: (self enteringEdgeFor: leaving).
		^ true ].
	^ false
]

{ #category : 'private - feasible tree' }
LmNetworkSimplexRun >> growTightTree: aSet [
	"Add to aSet, and to the tree, every node reached from it by tight connections."

	| todo |
	todo := (nodes select: [ :each | aSet includes: each ]) asOrderedCollection.
	[ todo isEmpty ] whileFalse: [
		| node |
		node := todo removeLast.
		(incident at: node) do: [ :each |
			| other |
			other := self otherEndOf: each from: node.
			((aSet includes: other) not and: [ (self slackOf: each) = 0 ]) ifTrue: [
				aSet add: other.
				treeEdges add: each.
				todo add: other ] ] ]
]

{ #category : 'private - finishing' }
LmNetworkSimplexRun >> highestLayerOf: aNode [
	"Answer the first layer aNode can be in: its minimum length below each predecessor."

	^ (incident at: aNode) inject: 1 into: [ :max :each |
		  each value == aNode
			  ifTrue: [ max max: (layers at: each key) + (self minimumLengthOf: each) ]
			  ifFalse: [ max ] ]
]

{ #category : 'private - finishing' }
LmNetworkSimplexRun >> incomingWeightOf: aNode [

	^ (incident at: aNode) inject: 0 into: [ :sum :each |
		  each value == aNode
			  ifTrue: [ sum + (self weightOf: each) ]
			  ifFalse: [ sum ] ]
]

{ #category : 'private - cut values' }
LmNetworkSimplexRun >> is: aNode below: anotherNode [

	^ (lim at: aNode) between: (low at: anotherNode) and: (lim at: anotherNode)
]

{ #category : 'accessing' }
LmNetworkSimplexRun >> layers [
	"Answer the layer of each node; run changes them in place."

	^ layers
]

{ #category : 'private - feasible tree' }
LmNetworkSimplexRun >> leastSlackEdgeLeaving: aSet [

	^ (edges select: [ :each | (aSet includes: each key) ~= (aSet includes: each value) ]) detectMin: [ :each | self slackOf: each ]
]

{ #category : 'private - finishing' }
LmNetworkSimplexRun >> lowestLayerOf: aNode [
	"Answer the last layer aNode can be in: its minimum length above each successor."

	^ (incident at: aNode) inject: Float infinity into: [ :min :each |
		  each key == aNode
			  ifTrue: [ min min: (layers at: each value) - (self minimumLengthOf: each) ]
			  ifFalse: [ min ] ]
]

{ #category : 'private - feasible tree' }
LmNetworkSimplexRun >> makeFeasibleTree [
	"Find a spanning tree of tight connections (no slack): grow it from the first node along tight connections; when it cannot grow, shift its nodes so that the connection leaving it with the least slack becomes tight."

	| inTree |
	inTree := IdentitySet with: nodes first.
	treeEdges := IdentitySet new.
	[
		self growTightTree: inTree.
		inTree size < nodes size ] whileTrue: [
			| edge delta |
			edge := self leastSlackEdgeLeaving: inTree.
			delta := (inTree includes: edge key)
				         ifTrue: [ self slackOf: edge ]
				         ifFalse: [ (self slackOf: edge) negated ].
			inTree do: [ :each | layers at: each put: (layers at: each) + delta ] ]
]

{ #category : 'private - exchanges' }
LmNetworkSimplexRun >> maximumExchanges [
	"Network simplex may in rare cases cycle; it usually needs far fewer exchanges than this."

	^ 10 * nodes size + 100
]

{ #category : 'private - edges' }
LmNetworkSimplexRun >> minimumLengthOf: aConnection [

	^ level minimumLengthBetween: aConnection key and: aConnection value
]

{ #category : 'private - finishing' }
LmNetworkSimplexRun >> normalize [
	"Shift the layers of my nodes so that the first one is 1."

	| shift |
	shift := (nodes inject: (layers at: nodes first) into: [ :min :each | min min: (layers at: each) ]) - 1.
	nodes do: [ :each | layers at: each put: (layers at: each) - shift ]
]

{ #category : 'private - edges' }
LmNetworkSimplexRun >> otherEndOf: aConnection from: aNode [

	^ aConnection key == aNode
		  ifTrue: [ aConnection value ]
		  ifFalse: [ aConnection key ]
]

{ #category : 'private - finishing' }
LmNetworkSimplexRun >> outgoingWeightOf: aNode [

	^ (incident at: aNode) inject: 0 into: [ :sum :each |
		  each key == aNode
			  ifTrue: [ sum + (self weightOf: each) ]
			  ifFalse: [ sum ] ]
]

{ #category : 'running' }
LmNetworkSimplexRun >> run [
	"Change the layers to give the smallest total weighted length, the first one being 1, then move the nodes that can go anywhere in a range to the least crowded layer of it."

	| exchanges |
	edges ifNotEmpty: [
		self makeFeasibleTree.
		self computeTree.
		exchanges := 0.
		[ exchanges < self maximumExchanges and: [ self exchangeOnce ] ] whileTrue: [ exchanges := exchanges + 1 ] ].
	self normalize.
	self balance
]

{ #category : 'initialization' }
LmNetworkSimplexRun >> setLevel: aLevel nodes: aCollectionOfNodes connections: aCollectionOfConnections layers: aDictionary [

	level := aLevel.
	nodes := aCollectionOfNodes asArray.
	edges := aCollectionOfConnections asArray.
	layers := aDictionary.
	incident := IdentityDictionary new.
	nodes do: [ :each | incident at: each put: OrderedCollection new ].
	edges do: [ :each | self addIncident: each ]
]

{ #category : 'private - edges' }
LmNetworkSimplexRun >> slackOf: aConnection [
	"Answer by how many layers aConnection is longer than its minimum length."

	^ (layers at: aConnection value) - (layers at: aConnection key) - (self minimumLengthOf: aConnection)
]

{ #category : 'private - exchanges' }
LmNetworkSimplexRun >> updateLayers [
	"Put every node at its minimum length from its parent in the tree, from the root down, so that tree edges are tight."

	postorder reversed allButFirst do: [ :each |
		| edge parent |
		edge := parents at: each.
		parent := self otherEndOf: edge from: each.
		layers at: each put: (edge value == each
			 ifTrue: [ (layers at: parent) + (self minimumLengthOf: edge) ]
			 ifFalse: [ (layers at: parent) - (self minimumLengthOf: edge) ]) ]
]

{ #category : 'private - cut values' }
LmNetworkSimplexRun >> visit: aNode [

	| lowest |
	lowest := counter.
	(treeAdjacency at: aNode) do: [ :each |
		((parents includesKey: aNode) and: [ (parents at: aNode) == each ]) ifFalse: [
			| child |
			child := self otherEndOf: each from: aNode.
			parents at: child put: each.
			self visit: child ] ].
	low at: aNode put: lowest.
	lim at: aNode put: counter.
	counter := counter + 1.
	postorder add: aNode
]

{ #category : 'private - edges' }
LmNetworkSimplexRun >> weightOf: aConnection [

	^ level weightBetween: aConnection key and: aConnection value
]
