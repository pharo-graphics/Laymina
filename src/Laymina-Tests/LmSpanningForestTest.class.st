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
	"Answer the spanning forest of the level of anArray (see levelOf:)."

	^ LmSpanningForest of: (self levelOf: anArray)
]

{ #category : 'private' }
LmSpanningForestTest >> levelOf: anArray [
	"Answer a level whose nodes are the models of the pairs of anArray, in order of appearance, joined by an edge per pair."

	| graph |
	graph := LmGraph new.
	anArray do: [ :pair | pair do: [ :each | (graph includesModel: each) ifFalse: [ graph addNode: each extent: 10 @ 10 ] ] ].
	anArray do: [ :pair | graph addEdgeFromModel: pair first toModel: pair last ].
	^ LmLevel childrenOf: graph
]

{ #category : 'private' }
LmSpanningForestTest >> modelsOfChildrenOf: aModel in: aForest [

	^ (aForest childrenOf: (aForest order detect: [ :each | each model = aModel ])) collect: [ :each | each model ] as: Array
]

{ #category : 'tests' }
LmSpanningForestTest >> testDeepestParentsAcceptCycles [

	| forest |
	forest := LmSpanningForest
		          of: (self levelOf: #( #( #a #b ) #( #b #c ) #( #c #a ) #( #c #d ) ))
		          parents: #deepest
		          order: [ :nodes | nodes ].
	self assert: forest order size equals: 4.
	self assert: (forest roots collect: [ :each | each model ] as: Array) equals: #( #a )
]

{ #category : 'tests' }
LmSpanningForestTest >> testDeepestParentsPutANodeUnderItsDeepestParent [

	| forest |
	forest := LmSpanningForest of: (self levelOf: #( #( #a #c ) #( #a #b ) #( #b #c ) )) parents: #deepest order: [ :nodes | nodes ].
	self assert: (self modelsOfChildrenOf: #a in: forest) equals: #( #b ).
	self assert: (self modelsOfChildrenOf: #b in: forest) equals: #( #c )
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
LmSpanningForestTest >> testFirstParentsPutANodeUnderTheFirstParentReachingIt [

	| forest |
	forest := self forestOf: #( #( #a #c ) #( #a #b ) #( #b #c ) ).
	self assert: (self modelsOfChildrenOf: #a in: forest) equals: #( #c #b )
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
LmSpanningForestTest >> testOrderSortsRootsAndChildren [

	| forest |
	forest := LmSpanningForest
		          of: (self levelOf: #( #( #a #b ) #( #a #c ) #( #x #y ) ))
		          parents: #first
		          order: [ :nodes | nodes asSortedCollection: [ :p :q | p model >= q model ] ].
	self assert: (forest roots collect: [ :each | each model ] as: Array) equals: #( #x #a ).
	self assert: (self modelsOfChildrenOf: #a in: forest) equals: #( #c #b )
]

{ #category : 'tests' }
LmSpanningForestTest >> testRootsAreNodesWithoutPredecessorThenCycleEntries [

	| forest |
	forest := self forestOf: #( #( #c #d ) #( #d #c ) #( #a #b ) ).
	self assert: (forest roots collect: [ :each | each model ] as: Array) equals: #( #a #c )
]
