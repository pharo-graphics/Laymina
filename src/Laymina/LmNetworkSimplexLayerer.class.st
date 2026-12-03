"
I am the default layering phase of `LmSugiyamaLayout`, the one dot uses (Gansner et al.): I give every node a layer so that the total length of the edges, each counted as many times as its weight, is as small as possible, while each edge crosses at least its minimum length (`LmEdge>>weight:`, `LmEdge>>minimumLength:`). Shorter edges cross fewer layers, so they need fewer dummy vertices: fewer bends, fewer crossings, narrower layers.

Choosing the layers is a linear program: minimize the sum of `weight * (layer of target - layer of source)` over the connections, with `layer of target - layer of source >= minimum length` for each. Its integer solutions come for free, and network simplex solves it on the graph itself, with a spanning tree:

1. **Feasible start.** The longest path layers of my superclass keep every minimum length.
2. **Tight tree.** A connection is tight when it is exactly as long as its minimum length. I grow a tree of tight connections from the first node; when it cannot grow, I shift all its nodes so that the connection leaving it with the least slack becomes tight, until the tree spans every node.
3. **Cut values.** Removing a tree edge splits the tree in two parts. Its cut value is the weight of the connections going from the part of its source to the part of its target, minus the weight of those going back. A negative cut value means that the total length shrinks if the two parts move apart along this edge and closer along another one.
4. **Exchanges.** While a tree edge has a negative cut value, I replace it by the connection crossing its cut the other way with the least slack, and recompute the layers from the new tree. When no cut value is negative, the total length is the smallest possible.
5. **Finishing.** Layers start at 1. A node whose incoming and outgoing connections weigh the same can go to any layer between its neighbors at the same cost: I put it on the least crowded one (balancing, as dot does).

```
   longest path                 network simplex
   layer 1  a       x           layer 1  a
   layer 2  b                   layer 2  b
   layer 3  c                   layer 3  c       x
   layer 4  d <---- x           layer 4  d <---- x
   x -> d crosses 3 layers      x -> d crosses 1 layer: total edge
   (2 dummies)                  length is the smallest possible
```

## Examples

```
LmNetworkSimplexLayerer exampleHangingNode.
LmSugiyamaLayout exampleLayererMeasures
```

## Design Rationale

- **The default, on measures.** With the other phases unchanged and measured with `LmLayoutMetrics` on fourteen graphs of the image (the three samples of `LmSugiyamaLayout` and eleven package reference graphs), compared with `LmShortEdgesLayerer`: crossings drop on eight graphs (the 400 Bloc classes from 2329 to 1942, Toplo from 1067 to 680, Kernel from 98 to 74), bends and edge length drop on ten (Toplo bends from 104 to 58, its edge length by 36 percent), and four graphs do not change. Crossings grow on two (Laymina 139 to 152, NewTools-Inspector 4 to 8). The area grows on five graphs (Toplo and Kernel by about a third): with shorter edges, nodes gather on fewer layers. The whole layout takes about as long: fewer dummies make the later phases faster.
- **Optimal.** On thirty random graphs of six nodes, compared with an exhaustive search, I always reach the smallest total length; longest path misses it on twelve, `LmShortEdgesLayerer` on two. Unlike it, I take weights into account.
- **Edges between the same two nodes** are one connection: their weights add up and the largest minimum length counts (`LmLevel>>weightBetween:and:`), as in dot. A connection reversed to break a cycle keeps the weight and minimum length of its edges.
- **Each connected part is solved alone**, since the method needs a spanning tree; each starts at layer 1.

## Usage

`LmSugiyamaLayout>>initialize` creates me; the layout sends me `layersOf:connections:` with acyclic connections, once per connected component. I create an `LmNetworkSimplexRun` for each connected part of them. I am stateless; `LmSugiyamaLayout class>>instanceShortEdgesLayering` uses the previous default.

## Implementation Notes

- Cut values are computed bottom-up, each from the cut values of the tree edges below it, with a postorder numbering (low and lim) that tells in constant time whether a node is below another, as in Gansner et al. and dagre.
- After each exchange I number the tree, compute the cut values and the layers again from scratch: each exchange costs about the size of the graph. dot only updates the part of the tree that changes. On the 400 Bloc classes I take about 50 ms, against 9 ms for `LmShortEdgesLayerer`.
- Deterministic: the leaving edge is the first tree edge with a negative cut value, the entering one the first with the least slack, in the order of the connections.
- The number of exchanges is capped (`LmNetworkSimplexRun>>maximumExchanges`): network simplex may cycle on degenerate exchanges, which dot guards against with a search limit.

## Invariants and Assumptions

- Layers start at 1 in each connected part and every connection goes down by at least its minimum length.
- The connections I am given are acyclic.

References: E. Gansner, E. Koutsofios, S. North, K.-P. Vo, A technique for drawing directed graphs, IEEE TSE 1993 (sections 2.3 and 2.4).
"
Class {
	#name : 'LmNetworkSimplexLayerer',
	#superclass : 'LmLongestPathLayerer',
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmNetworkSimplexLayerer class >> exampleHangingNode [
	"Inspect the layer of each node of a chain a -> b -> c -> d whose last edge is at least two layers long, with x hanging between a and d: d is in layer 5, and x sits right below a, its edge from a weighing three times more than its edge to d."

	<example>
	| level layers |
	level := LmLevel childrenOf: self hangingNodeGraph.
	layers := self instanceDefault layersOf: level connections: level connections.
	^ (level nodes collect: [ :each | each model -> (layers at: each) ]) asOrderedDictionary inspect
]

{ #category : 'private - demo' }
LmNetworkSimplexLayerer class >> hangingNodeGraph [
	"Answer a chain a -> b -> c -> d with a node x hanging between a and d, its edge from a of weight 3, and the edge from c to d at least two layers long."

	| graph |
	graph := LmGraph new.
	#( #a #b #c #d #x ) do: [ :each | graph addNode: each extent: 20 @ 10 ].
	graph addEdgeFromModel: #a toModel: #b.
	graph addEdgeFromModel: #b toModel: #c.
	(graph addEdgeFromModel: #c toModel: #d) minimumLength: 2.
	(graph addEdgeFromModel: #a toModel: #x) weight: 3.
	graph addEdgeFromModel: #x toModel: #d.
	^ graph
]

{ #category : 'layering' }
LmNetworkSimplexLayerer >> layersOf: aLevel connections: aCollection [
	"Start from the longest path layers, then, for each connected part, change them to give the smallest total of the lengths of the connections, each times its weight (LmLevel>>weightBetween:and:), keeping minimum lengths. Each part starts at layer 1."

	| layers |
	layers := super layersOf: aLevel connections: aCollection.
	(self partsOf: aLevel connections: aCollection) do: [ :part |
		| members |
		members := IdentitySet withAll: part.
		(LmNetworkSimplexRun
			 on: aLevel
			 nodes: part
			 connections: (aCollection select: [ :each | members includes: each key ])
			 layers: layers) run ].
	^ layers
]

{ #category : 'private' }
LmNetworkSimplexLayerer >> partFrom: aNode neighbors: aBlock seen: aSet [
	"Answer the nodes reached from aNode through the neighbors answered by aBlock, adding them to aSet."

	| part todo |
	part := OrderedCollection new.
	todo := OrderedCollection with: aNode.
	aSet add: aNode.
	[ todo isEmpty ] whileFalse: [
		| node |
		node := todo removeFirst.
		part add: node.
		(aBlock value: node) do: [ :each |
			(aSet includes: each) ifFalse: [
				aSet add: each.
				todo add: each ] ] ].
	^ part
]

{ #category : 'private' }
LmNetworkSimplexLayerer >> partsOf: aLevel connections: aCollection [
	"Answer the nodes of aLevel grouped by connected part, following aCollection in both directions, in the order of the level."

	| successors predecessors seen |
	successors := self adjacencyOf: aLevel from: aCollection using: [ :each | each ].
	predecessors := self adjacencyOf: aLevel from: aCollection using: [ :each | each value -> each key ].
	seen := IdentitySet new.
	^ aLevel nodes inject: OrderedCollection new into: [ :parts :each |
		  (seen includes: each) ifFalse: [
			  parts add: (self
				   partFrom: each
				   neighbors: [ :node |
					   OrderedCollection new
						   addAll: (successors at: node);
						   addAll: (predecessors at: node);
						   yourself ]
				   seen: seen) ].
		  parts ]
]
