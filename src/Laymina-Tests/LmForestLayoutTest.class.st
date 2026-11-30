"
I check what `LmForestLayout` decides for all tree layouts: here, in which direction the edges are followed to build the spanning forest (`edgeDirection`).
"
Class {
	#name : 'LmForestLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmForestLayoutTest >> forestOf: anArray with: aForestLayout [
	"Answer the spanning forest aForestLayout builds for a level whose nodes are the models of the pairs of anArray, in order of appearance, joined by an edge per pair."

	| graph |
	graph := LmGraph new.
	anArray do: [ :pair | pair do: [ :each | (graph includesModel: each) ifFalse: [ graph addNode: each extent: 10 @ 10 ] ] ].
	anArray do: [ :pair | graph addEdgeFromModel: pair first toModel: pair last ].
	^ aForestLayout forestOf: (LmLevel childrenOf: graph)
]

{ #category : 'private' }
LmForestLayoutTest >> modelsOfChildrenOf: aModel in: aForest [

	^ (aForest childrenOf: (aForest order detect: [ :each | each model = aModel ])) collect: [ :each | each model ] as: Array
]

{ #category : 'private' }
LmForestLayoutTest >> rootModelsOf: aForest [

	^ aForest roots collect: [ :each | each model ] as: Array
]

{ #category : 'tests' }
LmForestLayoutTest >> testBackwardEdgesKeepEveryParentOfANodeWithSeveral [
	"c has two parents, a and b: followed forward, b loses its edge to c; followed backward, both hang under c."

	| forest |
	forest := self forestOf: #( #( #a #c ) #( #b #c ) #( #c #d ) ) with: (LmTreeLayout new
		           edgeDirection: #backward;
		           yourself).
	self assert: (self rootModelsOf: forest) equals: #( #d ).
	self assert: (self modelsOfChildrenOf: #c in: forest) equals: #( #a #b )
]

{ #category : 'tests' }
LmForestLayoutTest >> testBackwardEdgesMakeTheTargetsTheRoots [

	| forest |
	forest := self forestOf: #( #( #a #b ) #( #a #c ) ) with: (LmTreeLayout new
		           edgeDirection: #backward;
		           yourself).
	self assert: (self rootModelsOf: forest) equals: #( #b #c ).
	self assert: (self modelsOfChildrenOf: #b in: forest) equals: #( #a ).
	self assert: (self modelsOfChildrenOf: #c in: forest) equals: #(  )
]

{ #category : 'tests' }
LmForestLayoutTest >> testBackwardEdgesWithDeepestParents [
	"Followed backward, a has two parents, b and c; b is the deepest one."

	| forest |
	forest := self forestOf: #( #( #a #b ) #( #b #c ) #( #a #c ) ) with: (LmTreeLayout new
		           edgeDirection: #backward;
		           parents: #deepest;
		           yourself).
	self assert: (self rootModelsOf: forest) equals: #( #c ).
	self assert: (self modelsOfChildrenOf: #b in: forest) equals: #( #a )
]

{ #category : 'tests' }
LmForestLayoutTest >> testBackwardTreeDrawsTheTargetsAbove [

	| graph result |
	graph := LmGraph new.
	graph layout: (LmTreeLayout new
		 edgeDirection: #backward;
		 yourself).
	graph nodes: #( #a #b ) extent: [ :each | 10 @ 10 ].
	graph addEdgeFromModel: #a toModel: #b.
	result := graph computeLayout.
	self assert: (result boundsOfModel: #b) top < (result boundsOfModel: #a) top
]

{ #category : 'tests' }
LmForestLayoutTest >> testEdgesAreFollowedForwardByDefault [

	self assert: LmTreeLayout new edgeDirection equals: #forward
]

{ #category : 'tests' }
LmForestLayoutTest >> testForwardEdgesKeepTheFirstParentOfANodeWithSeveral [

	| forest |
	forest := self forestOf: #( #( #a #c ) #( #b #c ) #( #c #d ) ) with: LmTreeLayout new.
	self assert: (self rootModelsOf: forest) equals: #( #a #b ).
	self assert: (self modelsOfChildrenOf: #b in: forest) equals: #(  )
]
