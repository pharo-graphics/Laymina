"
I check how `LmGraph` builds graphs: model lookup, insertion order, the building messages, layout inheritance and common containers, and the errors signaled for invalid graphs.
"
Class {
	#name : 'LmGraphTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'tests' }
LmGraphTest >> testAddNodeRegistersItByModel [

	| graph node |
	graph := LmGraph new.
	node := graph addNode: 'a' extent: 10 @ 20.
	self assert: (graph nodeFor: 'a' copy) identicalTo: node.
	self assert: node extent equals: 10 @ 20.
	self assert: node parent identicalTo: graph.
	self assert: graph children asArray equals: { node }
]

{ #category : 'tests - errors' }
LmGraphTest >> testAddingADuplicateModelRaisesError [

	| graph |
	graph := LmGraph new.
	graph addNode: #a extent: 1 @ 1.
	self should: [ graph addNode: #a extent: 1 @ 1 ] raise: LmInvalidGraphError
]

{ #category : 'tests - errors' }
LmGraphTest >> testAddingANodeUnderAForeignParentRaisesError [

	| graph foreign |
	graph := LmGraph new.
	foreign := LmGraph new addNode: #p extent: 1 @ 1.
	self should: [ graph addNode: #a extent: 1 @ 1 in: foreign ] raise: LmInvalidGraphError
]

{ #category : 'tests - errors' }
LmGraphTest >> testAddingAnEdgeToAForeignNodeRaisesError [

	| graph node foreign |
	graph := LmGraph new.
	node := graph addNode: #a extent: 1 @ 1.
	foreign := LmGraph new addNode: #b extent: 1 @ 1.
	self should: [ graph addEdgeFrom: node to: foreign ] raise: LmInvalidGraphError
]

{ #category : 'tests - errors' }
LmGraphTest >> testBeIdentityAfterAddingNodesRaisesError [

	| graph |
	graph := LmGraph new.
	graph addNode: #a extent: 1 @ 1.
	self should: [ graph beIdentity ] raise: LmInvalidGraphError
]

{ #category : 'tests' }
LmGraphTest >> testCommonContainerOfANodeAndItsChildIsTheParentOfTheNode [

	| graph parent child |
	graph := LmGraph new.
	parent := graph addNode: #p extent: 0 @ 0.
	child := graph addNode: #c extent: 0 @ 0 in: parent.
	self assert: (parent commonContainerWith: child) identicalTo: graph
]

{ #category : 'tests' }
LmGraphTest >> testCommonContainerOfSiblingsIsTheirParent [

	| graph parent first second |
	graph := LmGraph new.
	parent := graph addNode: #p extent: 0 @ 0.
	first := graph addNode: #a extent: 0 @ 0 in: parent.
	second := graph addNode: #b extent: 0 @ 0 in: parent.
	self assert: (first commonContainerWith: second) identicalTo: parent
]

{ #category : 'tests' }
LmGraphTest >> testEdgeModelDefaultsToTheModelsOfItsEnds [

	| graph edge |
	graph := LmGraph new.
	graph nodes: #( 1 2 ) extent: [ :each | 10 @ 10 ].
	edge := graph addEdgeFromModel: 1 toModel: 2.
	self assert: edge model equals: 1 -> 2
]

{ #category : 'tests' }
LmGraphTest >> testEdgesFromAddsAnEdgeFromTheAnsweredModel [

	| graph |
	graph := LmGraph new.
	graph
		nodes: {
			SequenceableCollection.
			OrderedCollection.
			Set }
		extent: [ :each | 10 @ 10 ].
	graph edgesFrom: #superclass.
	self
		assert: (graph edges collect: [ :each | each source model -> each target model ] as: Array)
		equals: { (SequenceableCollection -> OrderedCollection) }
]

{ #category : 'tests' }
LmGraphTest >> testEdgesToAllAddsAnEdgeToEachAnsweredModel [

	| graph |
	graph := LmGraph new.
	graph nodes: #( 1 2 3 ) extent: [ :each | 10 @ 10 ].
	graph edgesToAll: [ :each | #( 1 2 3 4 ) select: [ :other | other > each ] ].
	self assert: (graph edges collect: [ :each | each source model -> each target model ] as: Array) equals: {
		(1 -> 2).
		(1 -> 3).
		(2 -> 3) }
]

{ #category : 'tests' }
LmGraphTest >> testIdentityGraphComparesModelsByIdentity [

	| graph first |
	graph := LmGraph identity.
	first := 'a' copy.
	graph addNode: first extent: 1 @ 1.
	graph addNode: 'a' copy extent: 1 @ 1.
	self assert: graph nodes size equals: 2.
	self assert: (graph nodeFor: first) model identicalTo: first
]

{ #category : 'tests - errors' }
LmGraphTest >> testNodeForAMissingModelRaisesError [

	self should: [ LmGraph new nodeFor: #missing ] raise: LmInvalidGraphError
]

{ #category : 'tests' }
LmGraphTest >> testNodeInheritsTheLayoutOfItsParent [

	| graph parent child layout |
	graph := LmGraph new.
	layout := LmFlowLayout new.
	graph layout: layout.
	parent := graph addNode: #p extent: 0 @ 0.
	child := graph addNode: #c extent: 0 @ 0 in: parent.
	self assert: child effectiveLayout identicalTo: layout
]

{ #category : 'tests' }
LmGraphTest >> testNodeLayoutOverridesTheInheritedOne [

	| graph parent child layout |
	graph := LmGraph new.
	graph layout: LmFlowLayout new.
	parent := graph addNode: #p extent: 0 @ 0.
	layout := LmVerticalLineLayout new.
	parent layout: layout.
	child := graph addNode: #c extent: 0 @ 0 in: parent.
	self assert: child effectiveLayout identicalTo: layout
]

{ #category : 'tests' }
LmGraphTest >> testNodesExtentChildrenBuildsTheHierarchy [

	| graph |
	graph := LmGraph new.
	graph nodes: #( #a #b ) extent: [ :each | 10 @ 10 ] children: [ :each |
		each = #a
			ifTrue: [ #( #a1 #a2 ) ]
			ifFalse: [ #(  ) ] ].
	self assert: graph children size equals: 2.
	self assert: ((graph nodeFor: #a) children collect: [ :each | each model ] as: Array) equals: #( #a1 #a2 ).
	self assert: (graph nodeFor: #a2) parent identicalTo: (graph nodeFor: #a).
	self assert: (graph nodeFor: #b) isLeaf
]

{ #category : 'tests' }
LmGraphTest >> testNodesKeepInsertionOrder [

	| graph |
	graph := LmGraph new.
	graph nodes: #( 5 3 9 1 ) extent: [ :each | each @ each ].
	self assert: (graph nodes collect: [ :each | each model ] as: Array) equals: #( 5 3 9 1 )
]
