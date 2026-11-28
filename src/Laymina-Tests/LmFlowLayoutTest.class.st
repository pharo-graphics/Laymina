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
LmFlowLayoutTest >> testCenterAlignmentCentersNodesInTheirRow [

	self
		assert: (self topOfSmallIn: (LmFlowLayout new
			  alignment: #center;
			  yourself))
		equals: 15 @ 40
]

{ #category : 'tests' }
LmFlowLayoutTest >> testColumnAlignmentMovesNodesAcrossTheirColumn [

	| graph result |
	graph := LmGraph new.
	graph layout: (LmFlowLayout new
		 direction: #columns;
		 alignment: #end;
		 gap: 0;
		 yourself).
	graph addNode: #wide extent: 40 @ 10.
	graph addNode: #narrow extent: 10 @ 10.
	result := graph computeLayout.
	self assert: (result boundsOfModel: #narrow) origin equals: 30 @ 10
]

{ #category : 'tests' }
LmFlowLayoutTest >> testColumnsFillFromTopToBottom [

	| graph result |
	graph := LmGraph new.
	graph layout: (LmFlowLayout new
		 direction: #columns;
		 maximumLength: 50;
		 gap: 5;
		 yourself).
	graph nodes: (1 to: 4) extent: [ :each | 10 @ 20 ].
	result := graph computeLayout.
	self assert: (#( 1 2 3 4 ) collect: [ :each | (result boundsOfModel: each) origin ]) equals: {
		(0 @ 0).
		(0 @ 25).
		(15 @ 0).
		(15 @ 25) }
]

{ #category : 'tests' }
LmFlowLayoutTest >> testColumnsKeepTheirGaps [

	| graph result |
	graph := LmGraph new.
	graph layout: (LmFlowLayout new
		 direction: #columns;
		 maximumLength: 25;
		 horizontalGap: 20;
		 verticalGap: 5;
		 yourself).
	graph nodes: (1 to: 3) extent: [ :each | 10 @ 10 ].
	result := graph computeLayout.
	self assert: (result boundsOfModel: 2) origin equals: 0 @ 15.
	self assert: (result boundsOfModel: 3) origin equals: 30 @ 0
]

{ #category : 'tests' }
LmFlowLayoutTest >> testEndAlignmentPutsNodesAtTheBottomOfTheirRow [

	self
		assert: (self topOfSmallIn: (LmFlowLayout new
			  alignment: #end;
			  yourself))
		equals: 30 @ 40
]

{ #category : 'tests' }
LmFlowLayoutTest >> testFlowWrapsBeforeTheMaximumLength [

	| graph result |
	graph := LmGraph new.
	graph layout: (LmFlowLayout new
		 maximumLength: 50;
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
LmFlowLayoutTest >> testGapSetsBothGaps [

	| layout |
	layout := LmFlowLayout new gap: 7.
	self assert: layout horizontalGap equals: 7.
	self assert: layout verticalGap equals: 7
]

{ #category : 'tests' }
LmFlowLayoutTest >> testHorizontalAndVerticalGapsAreSeparate [

	| graph result |
	graph := LmGraph new.
	graph layout: (LmFlowLayout new
		 maximumLength: 25;
		 horizontalGap: 5;
		 verticalGap: 20;
		 yourself).
	graph nodes: (1 to: 3) extent: [ :each | 10 @ 10 ].
	result := graph computeLayout.
	self assert: (result boundsOfModel: 2) origin equals: 15 @ 0.
	self assert: (result boundsOfModel: 3) origin equals: 0 @ 30
]

{ #category : 'tests' }
LmFlowLayoutTest >> testNodeLongerThanTheMaximumGetsItsOwnLine [

	| graph result |
	graph := LmGraph new.
	graph layout: (LmFlowLayout new
		 maximumLength: 50;
		 gap: 0;
		 yourself).
	graph addNode: 1 extent: 80 @ 10.
	graph addNode: 2 extent: 10 @ 10.
	result := graph computeLayout.
	self assert: (result boundsOfModel: 1) origin equals: 0 @ 0.
	self assert: (result boundsOfModel: 2) origin equals: 0 @ 10
]

{ #category : 'tests' }
LmFlowLayoutTest >> testNodesOfARowAreTopAlignedByDefault [

	self assert: (self topOfSmallIn: LmFlowLayout new) equals: 0 @ 40
]

{ #category : 'tests' }
LmFlowLayoutTest >> testNodesPerLineFillsColumns [

	| graph result |
	graph := LmGraph new.
	graph layout: (LmFlowLayout new
		 direction: #columns;
		 nodesPerLine: 2;
		 gap: 0;
		 yourself).
	graph nodes: (1 to: 3) extent: [ :each | 10 @ 10 ].
	result := graph computeLayout.
	self assert: (result boundsOfModel: 2) origin equals: 0 @ 10.
	self assert: (result boundsOfModel: 3) origin equals: 10 @ 0
]

{ #category : 'tests' }
LmFlowLayoutTest >> testNodesPerLineIgnoresTheMaximumLength [

	| graph result |
	graph := LmGraph new.
	graph layout: (LmFlowLayout new
		 nodesPerLine: 2;
		 maximumLength: 5;
		 gap: 0;
		 yourself).
	graph nodes: (1 to: 3) extent: [ :each | 10 @ 10 ].
	result := graph computeLayout.
	self assert: (result boundsOfModel: 2) origin equals: 10 @ 0.
	self assert: (result boundsOfModel: 3) origin equals: 0 @ 10
]

{ #category : 'tests' }
LmFlowLayoutTest >> testNodesPerLineWrapsAfterThatManyNodes [

	| graph result |
	graph := LmGraph new.
	graph layout: (LmFlowLayout new
		 nodesPerLine: 3;
		 gap: 0;
		 yourself).
	graph nodes: (1 to: 5) extent: [ :each | 10 @ 10 ].
	result := graph computeLayout.
	self assert: (result boundsOfModel: 3) origin equals: 20 @ 0.
	self assert: (result boundsOfModel: 4) origin equals: 0 @ 10
]

{ #category : 'helpers' }
LmFlowLayoutTest >> topOfSmallIn: aLayout [
	"Lay out with aLayout a row of a 10 @ 40 node and a 10 @ 10 one, then a 10 @ 10 node on the next row; answer the top of the small node of the first row and the top of the second row."

	| graph result |
	graph := LmGraph new.
	graph layout: (aLayout
		 maximumLength: 20;
		 gap: 0;
		 yourself).
	graph addNode: #tall extent: 10 @ 40.
	graph addNode: #small extent: 10 @ 10.
	graph addNode: #next extent: 10 @ 10.
	result := graph computeLayout.
	^ (result boundsOfModel: #small) top @ (result boundsOfModel: #next) top
]
