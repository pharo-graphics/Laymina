"
I compute the layers of one connected part of a level for `LmNetworkSimplexLayerer` (see its comment for the method): starting from feasible layers, I build a tight spanning tree and exchange tree edges with a negative cut value until none is left, then put the first layer at 1 and balance. `run` changes the layers in place.

```
   feasible layers -> tight spanning tree -> cut values
        ^                                       |
        |   exchange a tree edge with a         v
        +-- negative cut value (layers move) <--+
   until no cut value is negative; then layers from 1, balanced
```

## Examples

```
LmNetworkSimplexRun exampleHangingNode
```

## Design Rationale

- I hold the state of one computation (the tree, its postorder numbering, the cut values), hence a run object rather than method temporaries passed around; the layerer stays stateless.
- `start` and `step` expose the computation one exchange at a time (`run` is `start`, `step` until it answers false, then the finishing), so it can be followed or checked between exchanges.

## Usage

`LmNetworkSimplexLayerer>>layersOf:connections:` creates me with `on:nodes:connections:layers:`, once per connected part, and sends `run` once.

## Implementation Notes

- I number the nodes and the connections from 1, so that parents, low, lim, layers, incidences, tree adjacencies, and the tails, heads, weights, minimum lengths, cut values and tree membership of the edges are arrays: with dictionaries keyed by node or connection, the lookups took most of the time (2000 nodes and 5000 edges: 5 s to 0.8 s). `layers`, `treeEdges` and `cutValueOf:` speak of the nodes and connections themselves.

- `low` and `lim` number the tree in postorder from the first node: a node is below another when its lim lies in the low .. lim range of the other, and the nodes below a node are `nodeAtLim` from its low to its lim. `cutValueAbove:` computes the cut value of the tree edge above a node from those below it (as in dagre), once, in `start`.
- An exchange is incremental, as in dot (Gansner et al. 1993, and dot's `update`): the smaller side of the cut of the leaving edge moves so that the entering edge becomes tight (`shiftAcross:toTighten:`); the cut values change only along the tree path joining the ends of the entering edge (`addCut:from:towards:forTails:`); only the subtrees of the nodes on that path are numbered again, the others keeping their numbers when they start at the same one (`invalidateFrom:upTo:`, `number:through:from:`).
- The leaving edge is searched in `treeList` from where the previous search stopped, taking the most negative of the first `searchSize` found (dot's `leave_edge`); the entering edge only among the connections of the nodes below the leaving edge, stopping at the first tight one.
- Ties are broken by these search orders, so among equally short layerings the one found can differ from a search over all edges.

## Invariants and Assumptions

- The nodes I am given are connected by the connections, which are acyclic, and the layers I am given keep every minimum length.
- Between steps, every tree edge is tight and each cut value is that of the current tree.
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
		'treeAdjacency',
		'parents',
		'low',
		'lim',
		'cutValues',
		'treeList',
		'nodeAtLim',
		'searchIndex',
		'originalNodes',
		'originalLayers',
		'originals',
		'edgeOfOriginal',
		'weights',
		'minimumLengths',
		'tails',
		'heads',
		'inTree'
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

{ #category : 'private - exchanges' }
LmNetworkSimplexRun >> addCut: aCut from: aNode towards: anotherNode forTails: aBoolean [
	"Walk up the tree from aNode to the lowest node also above anotherNode, and answer it. On the way, add aCut to the cut value of each tree edge whose lower end is its tail when aBoolean is true (its head when false), and subtract it from the others (dot's treeupdate)."

	| node |
	node := aNode.
	[ self is: anotherNode below: node ] whileFalse: [
		| edge |
		edge := parents at: node.
		cutValues at: edge put: ((tails at: edge) == node = aBoolean
			 ifTrue: [ (cutValues at: edge) + aCut ]
			 ifFalse: [ (cutValues at: edge) - aCut ]).
		node := self otherEndOf: edge from: node ].
	^ node
]

{ #category : 'initialization' }
LmNetworkSimplexRun >> addIncident: anEdge [

	(incident at: (tails at: anEdge)) add: anEdge.
	(incident at: (heads at: anEdge)) add: anEdge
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
LmNetworkSimplexRun >> collectTreeEdges [
	"Gather the tree edges in treeList, where the search for a leaving edge goes round, and in the tree adjacency of each node."

	treeList := edges select: [ :each | inTree at: each ].
	treeAdjacency := nodes collect: [ :each | OrderedCollection new ].
	treeList do: [ :each |
		(treeAdjacency at: (tails at: each)) add: each.
		(treeAdjacency at: (heads at: each)) add: each ].
	searchIndex := 1
]

{ #category : 'private - cut values' }
LmNetworkSimplexRun >> computeTree [
	"Number the whole tree in postorder from the first node (low and lim: a node is below another when its lim is in the low .. lim range of the other), then compute the cut value of every tree edge, children first."

	self collectTreeEdges.
	parents := Array new: nodes size.
	low := Array new: nodes size.
	lim := Array new: nodes size.
	nodeAtLim := Array new: nodes size.
	self number: nodes first through: nil from: 1.
	cutValues := Array new: edges size.
	1 to: nodes size - 1 do: [ :index |
		| node |
		node := nodeAtLim at: index.
		cutValues at: (parents at: node) put: (self cutValueAbove: node) ]
]

{ #category : 'private - cut values' }
LmNetworkSimplexRun >> cutValueAbove: aChild [
	"Answer the cut value of the tree edge joining aChild to its parent: the weight of the connections going from the tail side of the cut to the head side, minus the weight of those going back. It is computed from the cut values of the tree edges below aChild."

	| parentEdge childIsTail cut |
	parentEdge := parents at: aChild.
	childIsTail := (tails at: parentEdge) == aChild.
	cut := weights at: parentEdge.
	(incident at: aChild) do: [ :each |
		each == parentEdge ifFalse: [
			| pointsToHead weight |
			pointsToHead := (tails at: each) == aChild = childIsTail.
			weight := weights at: each.
			cut := pointsToHead
				       ifTrue: [ cut + weight ]
				       ifFalse: [ cut - weight ].
			(inTree at: each) ifTrue: [
				cut := pointsToHead
					       ifTrue: [ cut - (cutValues at: each) ]
					       ifFalse: [ cut + (cutValues at: each) ] ] ] ].
	^ cut
]

{ #category : 'accessing' }
LmNetworkSimplexRun >> cutValueOf: aTreeEdge [
	"Answer the cut value of aTreeEdge, a connection of the current spanning tree: the weight of the connections going from its tail side of the tree to its head side, minus the weight of those going back."

	^ cutValues at: (edgeOfOriginal at: aTreeEdge)
]

{ #category : 'private - exchanges' }
LmNetworkSimplexRun >> enteringEdgeFor: aTreeEdge [
	"Answer the connection with the least slack that crosses the cut of aTreeEdge in the opposite direction: into the part below aTreeEdge when aTreeEdge goes out of it, out of it otherwise. Only the connections of the nodes below aTreeEdge are looked at (their numbers form the low .. lim range of its lower end), and the first tight one is taken."

	| child outward best bestSlack |
	child := self lowerEndOf: aTreeEdge.
	outward := child == (heads at: aTreeEdge).
	best := nil.
	bestSlack := Float infinity.
	(low at: child) to: (lim at: child) do: [ :index |
		| node |
		node := nodeAtLim at: index.
		(incident at: node) do: [ :each |
			(self
				 is: each
				 leaving: node
				 outward: outward
				 below: child) ifTrue: [
					| slack |
					slack := self slackOf: each.
					slack < bestSlack ifTrue: [
						slack = 0 ifTrue: [ ^ each ].
						best := each.
						bestSlack := slack ] ] ] ].
	^ best
]

{ #category : 'private - exchanges' }
LmNetworkSimplexRun >> exchange: aLeavingEdge with: anEnteringEdge at: anIndex [
	"Put anEnteringEdge in the tree in place of aLeavingEdge (at anIndex in treeList), as dot does: move one side of the cut so that anEnteringEdge becomes tight, update the cut values only along the tree path joining the ends of anEnteringEdge, and number again only the subtrees of the nodes on that path."

	| cut ancestor ancestorLow |
	self shiftAcross: aLeavingEdge toTighten: anEnteringEdge.
	cut := cutValues at: aLeavingEdge.
	ancestor := self
		            addCut: cut
		            from: (tails at: anEnteringEdge)
		            towards: (heads at: anEnteringEdge)
		            forTails: true.
	self
		addCut: cut
		from: (heads at: anEnteringEdge)
		towards: (tails at: anEnteringEdge)
		forTails: false.
	ancestorLow := low at: ancestor.
	self invalidateFrom: (tails at: anEnteringEdge) upTo: ancestor.
	self invalidateFrom: (heads at: anEnteringEdge) upTo: ancestor.
	cutValues at: aLeavingEdge put: nil.
	cutValues at: anEnteringEdge put: cut negated.
	inTree
		at: aLeavingEdge put: false;
		at: anEnteringEdge put: true.
	treeList at: anIndex put: anEnteringEdge.
	self removeTreeEdge: aLeavingEdge from: (tails at: aLeavingEdge).
	self removeTreeEdge: aLeavingEdge from: (heads at: aLeavingEdge).
	(treeAdjacency at: (tails at: anEnteringEdge)) add: anEnteringEdge.
	(treeAdjacency at: (heads at: anEnteringEdge)) add: anEnteringEdge.
	self number: ancestor through: (parents at: ancestor) from: ancestorLow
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
				inTree at: each put: true.
				todo add: other ] ] ]
]

{ #category : 'private - finishing' }
LmNetworkSimplexRun >> highestLayerOf: aNode [
	"Answer the first layer aNode can be in: its minimum length below each predecessor."

	^ (incident at: aNode) inject: 1 into: [ :max :each |
		  (heads at: each) == aNode
			  ifTrue: [ max max: (layers at: (tails at: each)) + (minimumLengths at: each) ]
			  ifFalse: [ max ] ]
]

{ #category : 'private - finishing' }
LmNetworkSimplexRun >> incomingWeightOf: aNode [

	^ (incident at: aNode) inject: 0 into: [ :sum :each |
		  (heads at: each) == aNode
			  ifTrue: [ sum + (weights at: each) ]
			  ifFalse: [ sum ] ]
]

{ #category : 'private - exchanges' }
LmNetworkSimplexRun >> invalidateFrom: aNode upTo: anAncestor [
	"Mark the numbers of the nodes from aNode up to anAncestor as stale, so that number:through:from: does not keep their subtrees (dot's invalidate_path)."

	| node |
	node := aNode.
	[
		low at: node put: 0.
		node == anAncestor ] whileFalse: [ node := self otherEndOf: (parents at: node) from: node ]
]

{ #category : 'private - cut values' }
LmNetworkSimplexRun >> is: aNode below: anotherNode [

	^ (lim at: aNode) between: (low at: anotherNode) and: (lim at: anotherNode)
]

{ #category : 'private - exchanges' }
LmNetworkSimplexRun >> is: anEdge leaving: aNode outward: aBoolean below: aChild [
	"Answer whether anEdge of aNode, a node below aChild, joins a node that is not below aChild, going out of aNode when aBoolean is true, into it otherwise."

	^ (aBoolean
		   ifTrue: [ (tails at: anEdge) == aNode ]
		   ifFalse: [ (heads at: anEdge) == aNode ]) and: [ (self is: (self otherEndOf: anEdge from: aNode) below: aChild) not ]
]

{ #category : 'accessing' }
LmNetworkSimplexRun >> layers [
	"Answer the layer of each node, in the dictionary the run was given; run changes them."

	originalNodes doWithIndex: [ :each :index | originalLayers at: each put: (layers at: index) ].
	^ originalLayers
]

{ #category : 'private - feasible tree' }
LmNetworkSimplexRun >> leastSlackEdgeLeaving: aSet [

	^ (edges select: [ :each | (aSet includes: (tails at: each)) ~= (aSet includes: (heads at: each)) ]) detectMin: [ :each |
		  self slackOf: each ]
]

{ #category : 'private - exchanges' }
LmNetworkSimplexRun >> leavingEdgeIndex [
	"Answer the index in treeList of a tree edge with a negative cut value, or 0 if none: as dot, look from where the previous search stopped, going round, and take the most negative of the first ones found (searchSize)."

	| best found index |
	best := 0.
	found := 0.
	index := searchIndex.
	treeList size timesRepeat: [
		(cutValues at: (treeList at: index)) < 0 ifTrue: [
			(best = 0 or: [ (cutValues at: (treeList at: index)) < (cutValues at: (treeList at: best)) ]) ifTrue: [ best := index ].
			found := found + 1.
			found >= self searchSize ifTrue: [
				searchIndex := index.
				^ best ] ].
		index := index \\ treeList size + 1 ].
	searchIndex := index.
	^ best
]

{ #category : 'private - exchanges' }
LmNetworkSimplexRun >> lowerEndOf: aTreeEdge [
	"Answer the end of aTreeEdge that is below the other one in the tree."

	^ (lim at: (tails at: aTreeEdge)) < (lim at: (heads at: aTreeEdge))
		  ifTrue: [ tails at: aTreeEdge ]
		  ifFalse: [ heads at: aTreeEdge ]
]

{ #category : 'private - finishing' }
LmNetworkSimplexRun >> lowestLayerOf: aNode [
	"Answer the last layer aNode can be in: its minimum length above each successor."

	^ (incident at: aNode) inject: Float infinity into: [ :min :each |
		  (tails at: each) == aNode
			  ifTrue: [ min min: (layers at: (heads at: each)) - (minimumLengths at: each) ]
			  ifFalse: [ min ] ]
]

{ #category : 'private - feasible tree' }
LmNetworkSimplexRun >> makeFeasibleTree [
	"Find a spanning tree of tight connections (no slack): grow it from the first node along tight connections; when it cannot grow, shift its nodes so that the connection leaving it with the least slack becomes tight."

	| reached |
	reached := IdentitySet with: nodes first.
	inTree := Array new: edges size withAll: false.
	[
		self growTightTree: reached.
		reached size < nodes size ] whileTrue: [
			| edge delta |
			edge := self leastSlackEdgeLeaving: reached.
			delta := (reached includes: (tails at: edge))
				         ifTrue: [ self slackOf: edge ]
				         ifFalse: [ (self slackOf: edge) negated ].
			reached do: [ :each | layers at: each put: (layers at: each) + delta ] ]
]

{ #category : 'private - exchanges' }
LmNetworkSimplexRun >> maximumExchanges [
	"Network simplex may in rare cases cycle; it usually needs far fewer exchanges than this."

	^ 10 * nodes size + 100
]

{ #category : 'private - edges' }
LmNetworkSimplexRun >> minimumLengthOf: aConnection [

	^ minimumLengths at: aConnection
]

{ #category : 'private - finishing' }
LmNetworkSimplexRun >> normalize [
	"Shift the layers of my nodes so that the first one is 1."

	| shift |
	shift := (nodes inject: (layers at: nodes first) into: [ :min :each | min min: (layers at: each) ]) - 1.
	nodes do: [ :each | layers at: each put: (layers at: each) - shift ]
]

{ #category : 'private - cut values' }
LmNetworkSimplexRun >> number: aNode through: aParentEdge from: aLow [
	"Number aNode and the tree below it (away from aParentEdge, nil for the root) in postorder, starting at aLow, and answer the next free number. A subtree already numbered from aLow under the same parent edge is kept as it is (dot's dfs_range)."

	| next |
	((parents at: aNode ifAbsent: [ 0 ]) == aParentEdge and: [ (low at: aNode) = aLow ]) ifTrue: [ ^ (lim at: aNode) + 1 ].
	next := aLow.
	parents at: aNode put: aParentEdge.
	(treeAdjacency at: aNode) do: [ :each |
		each == aParentEdge ifFalse: [ next := self number: (self otherEndOf: each from: aNode) through: each from: next ] ].
	low at: aNode put: aLow.
	lim at: aNode put: next.
	nodeAtLim at: next put: aNode.
	^ next + 1
]

{ #category : 'initialization' }
LmNetworkSimplexRun >> numberConnections: aCollection as: aDictionary [
	"Number my edges from 1, one for each connection of aCollection, and keep for each number its tail and head (the numbers aDictionary gives the ends of the connection), its weight, its minimum length and the connection itself."

	| connections |
	connections := aCollection asArray.
	originals := connections.
	edgeOfOriginal := IdentityDictionary new.
	connections doWithIndex: [ :each :index | edgeOfOriginal at: each put: index ].
	edges := (1 to: connections size) asArray.
	tails := connections collect: [ :each | aDictionary at: each key ].
	heads := connections collect: [ :each | aDictionary at: each value ].
	weights := connections collect: [ :each | level weightBetween: each key and: each value ].
	minimumLengths := connections collect: [ :each | level minimumLengthBetween: each key and: each value ]
]

{ #category : 'private - edges' }
LmNetworkSimplexRun >> otherEndOf: anEdge from: aNode [

	^ (tails at: anEdge) == aNode
		  ifTrue: [ heads at: anEdge ]
		  ifFalse: [ tails at: anEdge ]
]

{ #category : 'private - finishing' }
LmNetworkSimplexRun >> outgoingWeightOf: aNode [

	^ (incident at: aNode) inject: 0 into: [ :sum :each |
		  (tails at: each) == aNode
			  ifTrue: [ sum + (weights at: each) ]
			  ifFalse: [ sum ] ]
]

{ #category : 'private' }
LmNetworkSimplexRun >> removeTreeEdge: anEdge from: aNode [
	"Take anEdge out of the tree adjacency of aNode, found by identity: comparing connections with = compares both their ends."

	| adjacency |
	adjacency := treeAdjacency at: aNode.
	adjacency removeAt: (adjacency identityIndexOf: anEdge)
]

{ #category : 'running' }
LmNetworkSimplexRun >> run [
	"Change the layers to give the smallest total weighted length, the first one being 1, then move the nodes that can go anywhere in a range to the least crowded layer of it, and write them in the dictionary of layers."

	| exchanges |
	edges ifNotEmpty: [
		self start.
		exchanges := 0.
		[ exchanges < self maximumExchanges and: [ self step ] ] whileTrue: [ exchanges := exchanges + 1 ] ].
	self normalize.
	self balance.
	self layers
]

{ #category : 'private - exchanges' }
LmNetworkSimplexRun >> searchSize [
	"Stop looking for a leaving edge after this many tree edges with a negative cut value, taking the most negative of them (dot's Search_size)."

	^ 30
]

{ #category : 'initialization' }
LmNetworkSimplexRun >> setLevel: aLevel nodes: aCollectionOfNodes connections: aCollectionOfConnections layers: aDictionary [
	"Number the nodes from 1 and the ends of the connections alike, so that the run looks up arrays instead of dictionaries; layers answers the layers of the nodes themselves."

	| numbers |
	level := aLevel.
	originalNodes := aCollectionOfNodes asArray.
	originalLayers := aDictionary.
	numbers := IdentityDictionary new.
	originalNodes doWithIndex: [ :each :index | numbers at: each put: index ].
	nodes := (1 to: originalNodes size) asArray.
	layers := originalNodes collect: [ :each | aDictionary at: each ].
	self numberConnections: aCollectionOfConnections as: numbers.
	incident := nodes collect: [ :each | OrderedCollection new ].
	edges do: [ :each | self addIncident: each ]
]

{ #category : 'private - exchanges' }
LmNetworkSimplexRun >> shiftAcross: aLeavingEdge toTighten: anEnteringEdge [
	"Move the side of the cut of aLeavingEdge with fewer nodes by the slack of anEnteringEdge, so that anEnteringEdge becomes tight while the tree edges on each side stay tight."

	| slack child delta belowCount |
	slack := self slackOf: anEnteringEdge.
	slack = 0 ifTrue: [ ^ self ].
	child := self lowerEndOf: aLeavingEdge.
	delta := (self is: (heads at: anEnteringEdge) below: child)
		         ifTrue: [ slack negated ]
		         ifFalse: [ slack ].
	belowCount := (lim at: child) - (low at: child) + 1.
	belowCount * 2 <= nodes size
		ifTrue: [ self shiftFrom: (low at: child) to: (lim at: child) by: delta ]
		ifFalse: [
			self shiftFrom: 1 to: (low at: child) - 1 by: delta negated.
			self shiftFrom: (lim at: child) + 1 to: nodes size by: delta negated ]
]

{ #category : 'private - exchanges' }
LmNetworkSimplexRun >> shiftFrom: aLow to: aLim by: anInteger [
	"Move the nodes numbered aLow to aLim by anInteger layers."

	aLow to: aLim do: [ :index |
		| node |
		node := nodeAtLim at: index.
		layers at: node put: (layers at: node) + anInteger ]
]

{ #category : 'private - edges' }
LmNetworkSimplexRun >> slackOf: anEdge [
	"Answer by how many layers anEdge is longer than its minimum length."

	^ (layers at: (heads at: anEdge)) - (layers at: (tails at: anEdge)) - (minimumLengths at: anEdge)
]

{ #category : 'running' }
LmNetworkSimplexRun >> start [
	"Build the first feasible tight spanning tree and its cut values; step then improves it."

	self makeFeasibleTree.
	self computeTree
]

{ #category : 'running' }
LmNetworkSimplexRun >> step [
	"Replace a tree edge with a negative cut value, if any, by the connection crossing its cut the other way with the least slack, and answer whether one was replaced (false once the layers are optimal)."

	| index leaving |
	index := self leavingEdgeIndex.
	index = 0 ifTrue: [ ^ false ].
	leaving := treeList at: index.
	self exchange: leaving with: (self enteringEdgeFor: leaving) at: index.
	^ true
]

{ #category : 'accessing' }
LmNetworkSimplexRun >> treeEdges [
	"Answer the connections of the current spanning tree."

	^ edges select: [ :each | inTree at: each ] thenCollect: [ :each | originals at: each ]
]

{ #category : 'private - edges' }
LmNetworkSimplexRun >> weightOf: aConnection [

	^ weights at: aConnection
]
