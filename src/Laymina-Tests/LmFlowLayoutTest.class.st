"
I check that `LmFlowLayout` wraps rows before the maximum width and gives a too wide node its own row.
"
Class {
	#name : 'LmFlowLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'tests' }
LmFlowLayoutTest >> testFlowWrapsBeforeTheMaximumWidth [

	| graph result |
	graph := LmGraph new.
	graph layout: (LmFlowLayout new
		 maximumWidth: 50;
		 gap: 5;
		 yourself).
	graph nodes: (1 to: 4) extent: [ :each | 20 @ 10 ].
	result := graph computeLayout.
	self assert: (#( 1 2 3 4 ) collect: [ :each | (result boundsOfModel: each) origin ]) equals: {
		(0 @ 0).
		(25 @ 0).
		(0 @ 15).
		(25 @ 15) }
]

{ #category : 'tests' }
LmFlowLayoutTest >> testNodeWiderThanTheMaximumGetsItsOwnRow [

	| graph result |
	graph := LmGraph new.
	graph layout: (LmFlowLayout new
		 maximumWidth: 50;
		 gap: 0;
		 yourself).
	graph addNode: 1 extent: 80 @ 10.
	graph addNode: 2 extent: 10 @ 10.
	result := graph computeLayout.
	self assert: (result boundsOfModel: 1) origin equals: 0 @ 0.
	self assert: (result boundsOfModel: 2) origin equals: 0 @ 10
]
