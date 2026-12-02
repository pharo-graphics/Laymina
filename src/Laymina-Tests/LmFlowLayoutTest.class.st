"
I check that `LmFlowLayout` wraps rows before the maximum width and gives a too wide node its own row.
"
Class {
	#name : 'LmFlowLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmFlowLayoutTest >> originsOf: aCollection laidOutWith: aLayout extent: aPoint [
	"Lay out with aLayout a node of extent aPoint for each element of aCollection; answer the origin of every node, in order."

	| graph result |
	graph := LmGraph new.
	graph layout: aLayout.
	graph nodes: aCollection extent: [ :each | aPoint ].
	result := graph computeLayout.
	^ aCollection collect: [ :each | (result boundsOfModel: each) origin ]
]

{ #category : 'tests - line order' }
LmFlowLayoutTest >> testAlternateColumnsRunUpward [

	self
		assert: (self
			 originsOf: (1 to: 6)
			 laidOutWith: (LmFlowLayout new
				  direction: #columns;
				  nodesPerLine: 3;
				  gap: 0;
				  lineOrder: #alternate;
				  yourself)
			 extent: 10 @ 10) asArray
		equals: {
			(0 @ 0).
			(0 @ 10).
			(0 @ 20).
			(10 @ 20).
			(10 @ 10).
			(10 @ 0) }
]

{ #category : 'tests - line order' }
LmFlowLayoutTest >> testAlternateRowEndsAtTheRightOfTheLongestRow [

	| graph result |
	graph := LmGraph new.
	graph layout: (LmFlowLayout new
		 maximumLength: 40;
		 gap: 0;
		 lineOrder: #alternate;
		 yourself).
	graph addNode: #a extent: 30 @ 10.
	graph addNode: #b extent: 10 @ 10.
	graph addNode: #c extent: 20 @ 10.
	graph addNode: #d extent: 10 @ 10.
	result := graph computeLayout.
	self assert: (result boundsOfModel: #c) origin equals: 20 @ 10.
	self assert: (result boundsOfModel: #d) origin equals: 10 @ 10
]

{ #category : 'tests - line order' }
LmFlowLayoutTest >> testAlternateRowStartsUnderTheEndOfThePreviousRow [

	self
		assert: (self
			 originsOf: (1 to: 5)
			 laidOutWith: (LmFlowLayout new
				  nodesPerLine: 3;
				  gap: 0;
				  lineOrder: #alternate;
				  yourself)
			 extent: 10 @ 10) asArray
		equals: {
			(0 @ 0).
			(10 @ 0).
			(20 @ 0).
			(20 @ 10).
			(10 @ 10) }
]

{ #category : 'tests - line order' }
LmFlowLayoutTest >> testAlternateRowsRunBackward [

	self
		assert: (self
			 originsOf: (1 to: 6)
			 laidOutWith: (LmFlowLayout new
				  nodesPerLine: 3;
				  gap: 0;
				  lineOrder: #alternate;
				  yourself)
			 extent: 10 @ 10) asArray
		equals: {
			(0 @ 0).
			(10 @ 0).
			(20 @ 0).
			(20 @ 10).
			(10 @ 10).
			(0 @ 10) }
]

{ #category : 'tests - aspect ratio' }
LmFlowLayoutTest >> testAspectRatioCountsTheGaps [

	| origins |
	origins := self
		           originsOf: (1 to: 9)
		           laidOutWith: (LmFlowLayout new
			            aspectRatio: 1;
			            gap: 10;
			            yourself)
		           extent: 10 @ 10.
	self assert: (origins at: 3) equals: 40 @ 0.
	self assert: (origins at: 4) equals: 0 @ 20
]

{ #category : 'tests - aspect ratio' }
LmFlowLayoutTest >> testAspectRatioIgnoresTheMaximumLength [

	| origins |
	origins := self
		           originsOf: (1 to: 4)
		           laidOutWith: (LmFlowLayout new
			            aspectRatio: 1;
			            maximumLength: 5;
			            gap: 0;
			            yourself)
		           extent: 10 @ 10.
	self assert: (origins at: 2) equals: 10 @ 0.
	self assert: (origins at: 3) equals: 0 @ 10
]

{ #category : 'tests - aspect ratio' }
LmFlowLayoutTest >> testAspectRatioIsTheWidthOverTheHeightOfColumns [

	| origins |
	origins := self
		           originsOf: (1 to: 16)
		           laidOutWith: (LmFlowLayout new
			            direction: #columns;
			            aspectRatio: 4;
			            gap: 0;
			            yourself)
		           extent: 10 @ 10.
	self assert: (origins at: 2) equals: 0 @ 10.
	self assert: (origins at: 3) equals: 10 @ 0.
	self assert: origins last equals: 70 @ 10
]

{ #category : 'tests - aspect ratio' }
LmFlowLayoutTest >> testAspectRatioIsUnusedByDefault [

	self assert: LmFlowLayout new aspectRatio isZero
]

{ #category : 'tests - aspect ratio' }
LmFlowLayoutTest >> testAspectRatioMakesAWideBlock [

	| origins |
	origins := self
		           originsOf: (1 to: 16)
		           laidOutWith: (LmFlowLayout new
			            aspectRatio: 4;
			            gap: 0;
			            yourself)
		           extent: 10 @ 10.
	self assert: (origins at: 8) equals: 70 @ 0.
	self assert: (origins at: 9) equals: 0 @ 10
]

{ #category : 'tests - aspect ratio' }
LmFlowLayoutTest >> testAspectRatioOfOneMakesASquareBlock [

	| origins |
	origins := self
		           originsOf: (1 to: 16)
		           laidOutWith: (LmFlowLayout new
			            aspectRatio: 1;
			            gap: 0;
			            yourself)
		           extent: 10 @ 10.
	self assert: (origins at: 4) equals: 30 @ 0.
	self assert: (origins at: 5) equals: 0 @ 10.
	self assert: origins last equals: 30 @ 30
]

{ #category : 'tests - aspect ratio' }
LmFlowLayoutTest >> testAspectRatioUsesTheShapeOfTheNodes [
	"Nodes four times as high as wide: a square block needs four times more nodes per row than rows."

	| origins |
	origins := self
		           originsOf: (1 to: 16)
		           laidOutWith: (LmFlowLayout new
			            aspectRatio: 1;
			            gap: 0;
			            yourself)
		           extent: 10 @ 40.
	self assert: (origins at: 8) equals: 70 @ 0.
	self assert: (origins at: 9) equals: 0 @ 40
]

{ #category : 'tests - aspect ratio' }
LmFlowLayoutTest >> testAspectRatioWithoutNodes [

	self assert: (self
		 originsOf: #(  )
		 laidOutWith: (LmFlowLayout new
			  aspectRatio: 1;
			  yourself)
		 extent: 10 @ 10) isEmpty
]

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

{ #category : 'tests - line order' }
LmFlowLayoutTest >> testLineOrderIsAChoiceParameter [

	| parameter |
	parameter := LmFlowLayout parameters detect: [ :each | each selector = #lineOrder ].
	self assert: parameter choices asArray equals: #( #sameDirection #alternate )
]

{ #category : 'tests - line order' }
LmFlowLayoutTest >> testLinesRunTheSameWayByDefault [

	self assert: LmFlowLayout new lineOrder equals: #sameDirection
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

{ #category : 'tests - aspect ratio' }
LmFlowLayoutTest >> testNodesPerLineIgnoresTheAspectRatio [

	| origins |
	origins := self
		           originsOf: (1 to: 4)
		           laidOutWith: (LmFlowLayout new
			            nodesPerLine: 1;
			            aspectRatio: 1;
			            gap: 0;
			            yourself)
		           extent: 10 @ 10.
	self assert: (origins at: 2) equals: 0 @ 10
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

{ #category : 'tests' }
LmFlowLayoutTest >> testStretchAlignmentGrowsNodesToTheThicknessOfTheirRow [

	| graph result |
	graph := LmGraph new.
	graph layout: (LmFlowLayout new
		 alignment: #stretch;
		 gap: 0;
		 yourself).
	graph addNode: #tall extent: 10 @ 40.
	graph addNode: #small extent: 20 @ 10.
	result := graph computeLayout.
	self assert: (result boundsOfModel: #small) equals: (10 @ 0 extent: 20 @ 40).
	self assert: (result boundsOfModel: #tall) equals: (0 @ 0 extent: 10 @ 40)
]

{ #category : 'tests' }
LmFlowLayoutTest >> testStretchAlignmentGrowsNodesToTheWidthOfTheirColumn [

	| graph result |
	graph := LmGraph new.
	graph layout: (LmFlowLayout new
		 direction: #columns;
		 alignment: #stretch;
		 gap: 0;
		 yourself).
	graph addNode: #wide extent: 40 @ 10.
	graph addNode: #narrow extent: 10 @ 20.
	result := graph computeLayout.
	self assert: (result boundsOfModel: #narrow) equals: (0 @ 10 extent: 40 @ 20)
]

{ #category : 'tests' }
LmFlowLayoutTest >> testStretchIsOneOfTheAlignmentChoices [

	self assert: ((LmFlowLayout parameters detect: [ :each | each selector = #alignment ]) choices includes: #stretch)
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
