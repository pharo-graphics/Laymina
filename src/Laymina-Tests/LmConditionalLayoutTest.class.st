Class {
	#name : 'LmConditionalLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmConditionalLayoutTest >> numbers: aCount [

	| graph |
	graph := LmGraph new.
	graph nodes: (1 to: aCount) extent: [ :each | 10 @ 10 ].
	^ graph
]

{ #category : 'private' }
LmConditionalLayoutTest >> resultOf: aGraph [
	"Lay out aGraph with even numbers in a column, the others in a row, the two groups 20 apart and top aligned."

	aGraph layout: (LmConditionalLayout new
		 condition: [ :each | each even ];
		 thenLayout: (LmVerticalLineLayout new
			  gap: 0;
			  yourself);
		 elseLayout: (LmHorizontalLineLayout new
			  gap: 0;
			  yourself);
		 arrangementLayout: (LmHorizontalLineLayout new
			  gap: 20;
			  alignment: #start;
			  yourself);
		 yourself).
	^ aGraph computeLayout
]

{ #category : 'tests' }
LmConditionalLayoutTest >> testEdgesInsideAGroupAreSeenByItsLayout [

	| graph result |
	graph := self numbers: 6.
	graph addEdgeFromModel: 2 toModel: 4.
	graph addEdgeFromModel: 2 toModel: 6.
	graph layout: (LmConditionalLayout new
		 condition: [ :each | each even ];
		 thenLayout: LmTreeLayout new;
		 yourself).
	result := graph computeLayout.
	self assert: (result boundsOfModel: 4) top > (result boundsOfModel: 2) bottom.
	self assert: (result boundsOfModel: 6) top equals: (result boundsOfModel: 4) top
]

{ #category : 'tests' }
LmConditionalLayoutTest >> testEveryNodeMatchesByDefault [

	self assert: (LmConditionalLayout new condition value: Object new)
]

{ #category : 'tests' }
LmConditionalLayoutTest >> testMatchingNodesUseTheThenLayout [

	| result |
	result := self resultOf: (self numbers: 6).
	self assert: (#( 2 4 6 ) collect: [ :each | (result boundsOfModel: each) origin ]) equals: {
		(0 @ 0).
		(0 @ 10).
		(0 @ 20) }
]

{ #category : 'tests' }
LmConditionalLayoutTest >> testNoMatchingNodeLeavesOnlyTheOtherGroup [

	| graph result |
	graph := LmGraph new.
	graph nodes: #( 1 3 5 ) extent: [ :each | 10 @ 10 ].
	result := self resultOf: graph.
	self assert: (result boundsOfModel: 1) origin equals: 0 @ 0.
	self assert: (result boundsOfModel: 5) origin equals: 20 @ 0
]

{ #category : 'tests' }
LmConditionalLayoutTest >> testOtherNodesUseTheElseLayoutNextToTheMatchingOnes [

	| result |
	result := self resultOf: (self numbers: 6).
	self assert: (#( 1 3 5 ) collect: [ :each | (result boundsOfModel: each) origin ]) equals: {
		(30 @ 0).
		(40 @ 0).
		(50 @ 0) }
]
