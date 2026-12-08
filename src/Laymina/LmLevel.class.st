"
I am what a layout algorithm sees: the sibling nodes of one container, their extents, and the edges joining two of them. I answer the adjacency layouts need (`successorsOf:`, `predecessorsOf:`, `neighborsOf:`, `connections`), the weight and minimum length of the edges between two nodes (`weightBetween:and:`, `minimumLengthBetween:and:`) and split myself into connected `components`.

```
   container                       level of the container
   +-----------------+             nodes:   a  B
   |  a ----> +-B--+ |             extents: a 20@10, B (laid out first)
   |          | c  | |             edges:   those joining two siblings
   |          +----+ |                      (a -> c is not one: it joins
   +-----------------+                      a and a child of B)
```

## Examples

```
LmLevel exampleComponents
```

## Design Rationale

- Layouts work on one level at a time, so each algorithm only deals with siblings; nesting is handled once, by `LmLayoutEngine`.
- Extents are given apart from the nodes because the extent of a compound node is computed by the engine, not stored in the node.
- Edges between the same two nodes, in either direction, count as one for placement: their weights add up and the largest minimum length counts. Both directions answer the same, since a layout may reverse a connection to break a cycle.
- When the graph is laid out from a previous result (`LmGraph>>computeLayoutFrom:`), the engine gives me the centers my kept nodes had there (`previousCenters`, `previousCenterOf:`); the levels made from me keep them (transposed with me). Force, stress, Sugiyama and the component packer read them; other layouts ignore them.
- Adjacency is built once, at creation, in edge order; loops and parallel edges are kept in `edges` (the router needs them) but dropped from the adjacency and from `connections`, which is what placement uses.

## Usage

1. `LmLayoutEngine>>layOut:` creates one level per container with `nodes:extents:edges:`; `childrenOf:` builds one from a container directly, to run a layout outside the engine.
2. `LmLayout>>place:` reads it; `components` creates sub-levels for `LmComponentPacker`.

I am immutable once created.

## Invariants and Assumptions

- Every edge I hold joins two of my nodes; every node has an extent.
"
Class {
	#name : 'LmLevel',
	#superclass : 'Object',
	#instVars : [
		'nodes',
		'extents',
		'edges',
		'successors',
		'predecessors',
		'weights',
		'minimumLengths',
		'previousCenters'
	],
	#category : 'Laymina-Engine',
	#package : 'Laymina',
	#tag : 'Engine'
}

{ #category : 'instance creation' }
LmLevel class >> childrenOf: aContainer [
	"Answer the level of the children of aContainer (a graph or a node) with their own extents and the edges joining two of them. Handy to run one layout outside LmLayoutEngine; compound children keep their minimum extent."

	| extents members |
	extents := IdentityDictionary new.
	aContainer children do: [ :each | extents at: each put: each extent ].
	members := IdentitySet withAll: aContainer children.
	^ self
		  nodes: aContainer children
		  extents: extents
		  edges: (aContainer graph edges select: [ :each | (members includes: each source) and: [ members includes: each target ] ])
]

{ #category : 'examples' }
LmLevel class >> exampleComponents [
	"Inspect the connected components of a class hierarchy level: one, since all classes descend from Collection."

	<example>
	^ self instanceCollectionHierarchy components inspect
]

{ #category : 'instances' }
LmLevel class >> instanceCollectionHierarchy [
	"The top level of a class hierarchy graph: its classes, their extents and the edges between them."

	<sampleInstance>
	^ self childrenOf: LmGraph instanceCollectionHierarchy
]

{ #category : 'instance creation' }
LmLevel class >> nodes: aSequence extents: aDictionary edges: anEdgeSequence [
	"Answer a level made of sibling nodes, their extents (node -> Point) and the edges joining them."

	^ self new setNodes: aSequence extents: aDictionary edges: anEdgeSequence
]

{ #category : 'private' }
LmLevel >> addWeightAndMinimumLengthOf: anEdge [
	"Record the weight and minimum length of anEdge for its two ends, in both directions: a layout may reverse a connection to break a cycle. A labelled edge spans two layers at least, so that a bend in the middle can carry its label."

	| minimumLength |
	minimumLength := anEdge hasLabel
		                 ifTrue: [ anEdge minimumLength max: 2 ]
		                 ifFalse: [ anEdge minimumLength ].
	{
		(anEdge source -> anEdge target).
		(anEdge target -> anEdge source) } do: [ :pair |
			| weightsOfEnd lengthsOfEnd |
			weightsOfEnd := weights at: pair key.
			weightsOfEnd at: pair value put: (weightsOfEnd at: pair value ifAbsent: [ 0 ]) + anEdge weight.
			lengthsOfEnd := minimumLengths at: pair key.
			lengthsOfEnd at: pair value put: ((lengthsOfEnd at: pair value ifAbsent: [ 1 ]) max: minimumLength) ]
]

{ #category : 'initialization' }
LmLevel >> buildAdjacency [

	successors := IdentityDictionary new.
	predecessors := IdentityDictionary new.
	weights := IdentityDictionary new.
	minimumLengths := IdentityDictionary new.
	nodes do: [ :each |
		successors at: each put: OrderedCollection new.
		predecessors at: each put: OrderedCollection new.
		weights at: each put: IdentityDictionary new.
		minimumLengths at: each put: IdentityDictionary new ].
	edges do: [ :each |
		each isLoop ifFalse: [
			((successors at: each source) includes: each target) ifFalse: [
				(successors at: each source) add: each target.
				(predecessors at: each target) add: each source ].
			self addWeightAndMinimumLengthOf: each ] ]
]

{ #category : 'components' }
LmLevel >> componentFrom: aNode visited: aSet [
	"Answer the level of the connected component of aNode, adding its nodes to aSet."

	| members todo |
	members := OrderedCollection new.
	todo := OrderedCollection with: aNode.
	aSet add: aNode.
	[ todo isEmpty ] whileFalse: [
		| current |
		current := todo removeFirst.
		members add: current.
		(self neighborsOf: current) do: [ :each |
			(aSet includes: each) ifFalse: [
				aSet add: each.
				todo add: each ] ] ].
	^ self restrictedTo: members
]

{ #category : 'components' }
LmLevel >> components [
	"Answer one level per connected component (edges taken in both directions), in the order of their first node."

	| visited components |
	visited := IdentitySet new.
	components := OrderedCollection new.
	nodes do: [ :each | (visited includes: each) ifFalse: [ components add: (self componentFrom: each visited: visited) ] ].
	^ components
]

{ #category : 'accessing' }
LmLevel >> connections [
	"Answer the distinct (source -> target) pairs used to place my nodes: loops and parallel edges are dropped."

	^ Array streamContents: [ :stream | nodes do: [ :each | (successors at: each) do: [ :target | stream nextPut: each -> target ] ] ]
]

{ #category : 'accessing' }
LmLevel >> edges [
	"Answer all the edges between my nodes, loops and parallel edges included."

	^ edges
]

{ #category : 'accessing' }
LmLevel >> extentOf: aNode [

	^ extents at: aNode
]

{ #category : 'previous layout' }
LmLevel >> hasPrevious [
	"Answer whether some of my nodes had a center in a previous layout."

	^ nodes anySatisfy: [ :each | self previousCenters includesKey: each ]
]

{ #category : 'accessing' }
LmLevel >> isEmpty [

	^ nodes isEmpty
]

{ #category : 'accessing' }
LmLevel >> minimumLengthBetween: aNode and: anotherNode [
	"Answer the largest minimum length of the edges joining aNode and anotherNode, in either direction (1 without any)."

	^ (minimumLengths at: aNode) at: anotherNode ifAbsent: [ 1 ]
]

{ #category : 'accessing' }
LmLevel >> neighborsOf: aNode [
	"Answer the distinct nodes joined to aNode in either direction."

	| result |
	result := OrderedCollection withAll: (successors at: aNode).
	(predecessors at: aNode) do: [ :each | (result includes: each) ifFalse: [ result add: each ] ].
	^ result
]

{ #category : 'accessing' }
LmLevel >> nodes [

	^ nodes
]

{ #category : 'accessing' }
LmLevel >> predecessorsOf: aNode [
	"Answer the distinct nodes having an edge to aNode, in edge order, loops excluded."

	^ predecessors at: aNode
]

{ #category : 'previous layout' }
LmLevel >> previousCenterOf: aNode [
	"Answer the center aNode had in the previous layout, or nil when it is new or I am laid out from scratch."

	^ self previousCenters at: aNode ifAbsent: [ nil ]
]

{ #category : 'previous layout' }
LmLevel >> previousCenters [
	"Answer the centers my nodes had in a previous layout (node -> Point, in the coordinates of their container), for the nodes kept since; empty when laid out from scratch."

	^ previousCenters ifNil: [ IdentityDictionary new ]
]

{ #category : 'converting' }
LmLevel >> reorderedAs: aSequence [
	"Answer a level with my nodes in the order of aSequence, which holds each of them once, and my extents, edges and previous centers."

	^ (self class nodes: aSequence extents: extents edges: edges)
		  setPreviousCenters: previousCenters;
		  yourself
]

{ #category : 'components' }
LmLevel >> restrictedTo: aCollectionOfNodes [
	"Answer the level of those of my nodes in aCollectionOfNodes, in my order, with the edges joining two of them and my previous centers."

	| members |
	members := IdentitySet withAll: aCollectionOfNodes.
	^ (self class
		   nodes: (nodes select: [ :each | members includes: each ])
		   extents: extents
		   edges: (edges select: [ :each | (members includes: each source) and: [ members includes: each target ] ]))
		  setPreviousCenters: previousCenters;
		  yourself
]

{ #category : 'converting' }
LmLevel >> reversed [
	"Answer a level with my nodes, extents, edges and previous centers where every edge is followed from its target to its source: successors and predecessors are swapped, so that a layout written for one direction of the edges can follow the other one. The edges themselves are kept as they are."

	^ (self class nodes: nodes extents: extents edges: edges)
		  swapDirections;
		  setPreviousCenters: previousCenters;
		  yourself
]

{ #category : 'initialization' }
LmLevel >> setNodes: aSequence extents: aDictionary edges: anEdgeSequence [

	nodes := aSequence asArray.
	extents := aDictionary.
	edges := anEdgeSequence asArray.
	self buildAdjacency
]

{ #category : 'previous layout' }
LmLevel >> setPreviousCenters: aDictionary [
	"Private: set by the engine, and passed on to the levels made from me."

	previousCenters := aDictionary
]

{ #category : 'accessing' }
LmLevel >> size [

	^ nodes size
]

{ #category : 'previous layout' }
LmLevel >> startCentersFrom: aPlacement [
	"Answer the centers a layout that moves nodes step by step starts from (node -> Point): a kept node starts at its previous center; a new node at the mean center of its neighbors already placed, a little apart so that two new nodes do not start at the same point; a new node with no such neighbor where aPlacement puts it."

	| centers todo random progress |
	centers := IdentityDictionary new.
	nodes do: [ :each | (self previousCenterOf: each) ifNotNil: [ :center | centers at: each put: center ] ].
	todo := nodes reject: [ :each | centers includesKey: each ].
	random := Random seed: 42.
	progress := true.
	[ todo isNotEmpty and: [ progress ] ] whileTrue: [
		progress := false.
		todo := todo reject: [ :each |
			        | placed |
			        placed := (self neighborsOf: each) select: [ :neighbor | centers includesKey: neighbor ].
			        placed isNotEmpty and: [
				        centers at: each put: (placed inject: 0 @ 0 into: [ :sum :neighbor | sum + (centers at: neighbor) ]) / placed size
					        + (random next - 0.5 @ (random next - 0.5) * 20).
				        progress := true ] ] ].
	todo do: [ :each | centers at: each put: (aPlacement centerOf: each) ].
	^ centers
]

{ #category : 'accessing' }
LmLevel >> successorsOf: aNode [
	"Answer the distinct nodes aNode has an edge to, in edge order, loops excluded."

	^ successors at: aNode
]

{ #category : 'private' }
LmLevel >> swapDirections [
	"Follow every edge from its target to its source. Weights and minimum lengths are kept in both directions already."

	| formerSuccessors |
	formerSuccessors := successors.
	successors := predecessors.
	predecessors := formerSuccessors
]

{ #category : 'converting' }
LmLevel >> transposed [
	"Answer a level with my nodes and edges whose extents and previous centers are transposed (x and y swapped), so that a layout written for one direction can place me in the other one."

	| transposed centers |
	transposed := IdentityDictionary new.
	nodes do: [ :each | transposed at: each put: (self extentOf: each) transposed ].
	centers := IdentityDictionary new.
	self previousCenters keysAndValuesDo: [ :node :center | centers at: node put: center transposed ].
	^ (self class nodes: nodes extents: transposed edges: edges)
		  setPreviousCenters: centers;
		  yourself
]

{ #category : 'accessing' }
LmLevel >> weightBetween: aNode and: anotherNode [
	"Answer the total weight of the edges joining aNode and anotherNode, in either direction (0 without any)."

	^ (weights at: aNode) at: anotherNode ifAbsent: [ 0 ]
]
