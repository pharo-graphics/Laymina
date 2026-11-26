"
I check `LmSpanningForest`: roots (nodes without predecessor, then cycle entries), the first parent reaching a node, depths in walk order, height and leaf counts.
"
Class {
	#name : 'LmSpanningForestTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmSpanningForestTest >> forestOf: anArray [
	"Answer the spanning forest of a level whose nodes are the models of the pairs of anArray, in order of appearance, joined by an edge per pair."

	| graph |
	graph := LmGraph new.
	anArray do: [ :pair | pair do: [ :each | (graph includesModel: each) ifFalse: [ graph addNode: each extent: 10 @ 10 ] ] ].
	anArray do: [ :pair | graph addEdgeFromModel: pair first toModel: pair last ].
	^ LmSpanningForest of: (LmLevel childrenOf: graph)
]

{ #category : 'tests' }
LmSpanningForestTest >> testDepthsHeightAndLeafCounts [

	| forest root |
	forest := self forestOf: #( #( #a #b ) #( #a #c ) #( #b #d ) ).
	root := forest roots first.
	self assert: (forest order collect: [ :each | forest depthOf: each ] as: Array) equals: #( 0 1 2 1 ).
	self assert: forest height equals: 3.
	self assert: (forest leafCountOf: root) equals: 2
]

{ #category : 'tests' }
LmSpanningForestTest >> testNodeKeepsTheFirstParentReachingIt [

	| forest |
	forest := self forestOf: #( #( #a #b ) #( #a #c ) #( #b #d ) #( #c #d ) ).
	self assert: ((forest childrenOf: forest roots first) collect: [ :each | each model ] as: Array) equals: #( #b #c ).
	self
		assert: ((forest childrenOf: (forest order detect: [ :each | each model = #b ])) collect: [ :each | each model ] as: Array)
		equals: #( #d ).
	self assert: (forest childrenOf: (forest order detect: [ :each | each model = #c ])) isEmpty
]

{ #category : 'tests' }
LmSpanningForestTest >> testRootsAreNodesWithoutPredecessorThenCycleEntries [

	| forest |
	forest := self forestOf: #( #( #c #d ) #( #d #c ) #( #a #b ) ).
	self assert: (forest roots collect: [ :each | each model ] as: Array) equals: #( #a #c )
]
