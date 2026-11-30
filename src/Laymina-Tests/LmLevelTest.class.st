"
I check the adjacency of `LmLevel`: connections without loops nor parallel edges, neighbors, and connected components.
"
Class {
	#name : 'LmLevelTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmLevelTest >> levelOf: aGraph [

	| extents |
	extents := IdentityDictionary new.
	aGraph nodes do: [ :each | extents at: each put: each extent ].
	^ LmLevel nodes: aGraph children extents: extents edges: aGraph edges
]

{ #category : 'tests' }
LmLevelTest >> testComponentKeepsOnlyItsEdges [

	| graph level |
	graph := LmGraph new.
	graph nodes: #( 1 2 3 ) extent: [ :each | 1 @ 1 ].
	graph addEdgeFromModel: 1 toModel: 2.
	level := self levelOf: graph.
	self assert: level components first edges size equals: 1.
	self assert: level components last edges isEmpty
]

{ #category : 'tests' }
LmLevelTest >> testComponentsFollowEdgesInBothDirections [

	| graph level components |
	graph := LmGraph new.
	graph nodes: #( 1 2 3 4 5 ) extent: [ :each | 1 @ 1 ].
	graph addEdgeFromModel: 3 toModel: 1.
	graph addEdgeFromModel: 4 toModel: 2.
	level := self levelOf: graph.
	components := level components collect: [ :each | each nodes collect: [ :node | node model ] ].
	self assert: components asArray equals: #( #( 1 3 ) #( 2 4 ) #( 5 ) )
]

{ #category : 'tests' }
LmLevelTest >> testConnectionsDropLoopsAndParallelEdges [

	| graph level |
	graph := LmGraph new.
	graph nodes: #( 1 2 ) extent: [ :each | 1 @ 1 ].
	graph addEdgeFromModel: 1 toModel: 2.
	graph addEdgeFromModel: 1 toModel: 2.
	graph addEdgeFromModel: 2 toModel: 2.
	level := self levelOf: graph.
	self assert: level connections size equals: 1.
	self assert: level edges size equals: 3
]

{ #category : 'tests' }
LmLevelTest >> testMinimumLengthBetweenIsTheLargestOfTheEdges [

	| graph level |
	graph := LmGraph new.
	#( #a #b ) do: [ :each | graph addNode: each extent: 10 @ 10 ].
	(graph addEdgeFromModel: #a toModel: #b) minimumLength: 2.
	(graph addEdgeFromModel: #b toModel: #a) minimumLength: 3.
	graph addEdgeFromModel: #a toModel: #b.
	level := self levelOf: graph.
	self assert: (level minimumLengthBetween: (graph nodeFor: #a) and: (graph nodeFor: #b)) equals: 3
]

{ #category : 'tests' }
LmLevelTest >> testNeighborsCombineSuccessorsAndPredecessors [

	| graph level |
	graph := LmGraph new.
	graph nodes: #( 1 2 3 ) extent: [ :each | 1 @ 1 ].
	graph addEdgeFromModel: 1 toModel: 2.
	graph addEdgeFromModel: 3 toModel: 1.
	level := self levelOf: graph.
	self assert: ((level neighborsOf: (graph nodeFor: 1)) collect: [ :each | each model ] as: Array) equals: #( 2 3 )
]

{ #category : 'tests' }
LmLevelTest >> testRestrictedToKeepsTheNodesInOrderAndTheEdgesBetweenThem [

	| graph level part |
	graph := LmGraph new.
	graph nodes: #( #a #b #c #d ) extent: [ :each | 10 @ 10 ].
	graph addEdgeFromModel: #a toModel: #c.
	graph addEdgeFromModel: #a toModel: #b.
	graph addEdgeFromModel: #c toModel: #d.
	level := LmLevel childrenOf: graph.
	part := level restrictedTo: {
		        (graph nodeFor: #c).
		        (graph nodeFor: #a) }.
	self assert: (part nodes collect: [ :each | each model ]) equals: #( #a #c ).
	self assert: (part edges collect: [ :each | each target model ]) equals: #( #c ).
	self assert: (part extentOf: (graph nodeFor: #a)) equals: 10 @ 10
]

{ #category : 'tests' }
LmLevelTest >> testReversedFollowsEdgesFromTargetToSource [

	| graph level reversed a b c |
	graph := LmGraph new.
	graph nodes: #( #a #b #c ) extent: [ :each | 10 @ 10 ].
	graph addEdgeFromModel: #a toModel: #b.
	graph addEdgeFromModel: #a toModel: #c.
	level := LmLevel childrenOf: graph.
	a := graph nodeFor: #a.
	b := graph nodeFor: #b.
	c := graph nodeFor: #c.
	reversed := level reversed.
	self assert: (reversed successorsOf: b) asArray equals: { a }.
	self assert: (reversed successorsOf: a) isEmpty.
	self assert: (reversed predecessorsOf: a) asArray equals: {
		b.
		c }.
	self assert: reversed connections asArray equals: {
		(b -> a).
		(c -> a) }.
	self assert: reversed nodes asArray equals: level nodes asArray.
	self assert: (reversed extentOf: a) equals: 10 @ 10
]

{ #category : 'tests' }
LmLevelTest >> testTransposedSwapsExtentsAndKeepsNodesAndEdges [

	| graph level transposed |
	graph := LmGraph new.
	graph addNode: #a extent: 30 @ 10.
	graph addNode: #b extent: 20 @ 5.
	graph addEdgeFromModel: #a toModel: #b.
	level := LmLevel childrenOf: graph.
	transposed := level transposed.
	self assert: (transposed extentOf: (graph nodeFor: #a)) equals: 10 @ 30.
	self assert: transposed nodes asArray equals: level nodes asArray.
	self assert: transposed connections asArray equals: level connections asArray
]

{ #category : 'tests' }
LmLevelTest >> testWeightBetweenAddsTheEdgesInBothDirections [

	| graph level |
	graph := LmGraph new.
	#( #a #b #c ) do: [ :each | graph addNode: each extent: 10 @ 10 ].
	(graph addEdgeFromModel: #a toModel: #b) weight: 2.
	(graph addEdgeFromModel: #a toModel: #b) weight: 3.
	graph addEdgeFromModel: #b toModel: #a.
	graph addEdgeFromModel: #b toModel: #c.
	level := self levelOf: graph.
	self assert: (level weightBetween: (graph nodeFor: #a) and: (graph nodeFor: #b)) equals: 6.
	self assert: (level weightBetween: (graph nodeFor: #b) and: (graph nodeFor: #a)) equals: 6.
	self assert: (level weightBetween: (graph nodeFor: #c) and: (graph nodeFor: #b)) equals: 1
]
