"
I check `LmGridLayout`: square and fixed column counts, and cells sized by their widest and tallest nodes.
"
Class {
	#name : 'LmGridLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmGridLayoutTest >> boundsIn: aLayout [
	"Lay out with aLayout four nodes in two columns: 40 @ 40 and 10 @ 10, then 10 @ 10 and 10 @ 40. Answer the bounds of the third one, alone in a 40 @ 40 cell at 0 @ 40."

	| graph |
	graph := LmGraph new.
	graph layout: (aLayout
		 columns: 2;
		 gap: 0;
		 yourself).
	graph addNode: #big extent: 40 @ 40.
	graph addNode: #other extent: 10 @ 10.
	graph addNode: #small extent: 10 @ 10.
	graph addNode: #tall extent: 10 @ 40.
	^ graph computeLayout boundsOfModel: #small
]

{ #category : 'private' }
LmGridLayoutTest >> resultOf: aLayout count: anInteger [

	| graph |
	graph := LmGraph new.
	graph layout: aLayout.
	graph nodes: (1 to: anInteger) extent: [ :each | 10 @ 10 ].
	^ graph computeLayout
]

{ #category : 'tests - order' }
LmGridLayoutTest >> rowOrderWith: aLayout [
	"Lay out #b, #c (40 @ 40, two neighbors) and #a (10 @ 10) in one row; answer the models from left to right."

	| graph result |
	graph := LmGraph new.
	graph addNode: #b extent: 20 @ 20.
	graph addNode: #c extent: 40 @ 40.
	graph addNode: #a extent: 10 @ 10.
	graph addEdgeFromModel: #c toModel: #b.
	graph addEdgeFromModel: #c toModel: #a.
	graph layout: (aLayout
		 columns: 3;
		 yourself).
	result := graph computeLayout.
	^ #( #a #b #c ) asSortedCollection: [ :x :y | (result boundsOfModel: x) left <= (result boundsOfModel: y) left ]
]

{ #category : 'tests' }
LmGridLayoutTest >> testColumnCountNeverExceedsNodeCount [

	self
		assert: ((LmGridLayout new
			  columns: 5;
			  yourself) columnCountFor: 3)
		equals: 3
]

{ #category : 'tests' }
LmGridLayoutTest >> testColumnsAreAsWideAsTheirWidestNode [

	| graph result |
	graph := LmGraph new.
	graph layout: (LmGridLayout new
		 columns: 2;
		 gap: 0;
		 yourself).
	graph addNode: 1 extent: 30 @ 10.
	graph addNode: 2 extent: 10 @ 10.
	graph addNode: 3 extent: 10 @ 10.
	result := graph computeLayout.
	self assert: (result boundsOfModel: 2) origin equals: 30 @ 0.
	self assert: (result boundsOfModel: 3) floatCenter equals: 15 @ 15
]

{ #category : 'tests' }
LmGridLayoutTest >> testColumnsTurnSquareOff [

	| layout |
	layout := LmGridLayout new
		          columns: 2;
		          yourself.
	self deny: layout isSquare.
	self assert: (layout columnCountFor: 9) equals: 2
]

{ #category : 'tests' }
LmGridLayoutTest >> testEndAlignmentPutsANodeAtTheBottomRightOfItsCell [

	self
		assert: (self boundsIn: (LmGridLayout new
			  horizontalAlignment: #end;
			  verticalAlignment: #end;
			  yourself)) origin
		equals: 30 @ 70
]

{ #category : 'tests' }
LmGridLayoutTest >> testGapSetsBothGaps [

	| layout |
	layout := LmGridLayout new gap: 7.
	self assert: layout horizontalGap equals: 7.
	self assert: layout verticalGap equals: 7
]

{ #category : 'tests' }
LmGridLayoutTest >> testHorizontalAndVerticalGapsAreSeparate [

	| graph |
	graph := LmGraph new.
	graph layout: (LmGridLayout new
		 columns: 2;
		 horizontalGap: 5;
		 verticalGap: 20;
		 yourself).
	graph nodes: (1 to: 4) extent: [ :each | 10 @ 10 ].
	self assert: (graph computeLayout boundsOfModel: 4) origin equals: 15 @ 30
]

{ #category : 'tests' }
LmGridLayoutTest >> testNodesAreCenteredInTheirCellByDefault [

	self assert: (self boundsIn: LmGridLayout new) origin equals: 15 @ 55
]

{ #category : 'tests - order' }
LmGridLayoutTest >> testOrderByArea [

	self
		assert: (self rowOrderWith: (LmGridLayout new
			  order: #area;
			  yourself)) asArray
		equals: #( #c #b #a )
]

{ #category : 'tests - order' }
LmGridLayoutTest >> testOrderByDegree [

	self
		assert: (self rowOrderWith: (LmGridLayout new
			  order: #degree;
			  yourself)) first
		equals: #c
]

{ #category : 'tests - order' }
LmGridLayoutTest >> testOrderByName [

	self
		assert: (self rowOrderWith: (LmGridLayout new
			  order: #name;
			  yourself)) asArray
		equals: #( #a #b #c )
]

{ #category : 'tests - order' }
LmGridLayoutTest >> testOrderIsGivenByDefault [

	self assert: LmGridLayout new order equals: #given.
	self assert: (self rowOrderWith: LmGridLayout new) asArray equals: #( #b #c #a )
]

{ #category : 'tests - order' }
LmGridLayoutTest >> testSortBlockWinsOverTheOrder [

	self
		assert: (self rowOrderWith: (LmGridLayout new
			  order: #name;
			  sortBlock: [ :x :y | x >= y ];
			  yourself)) asArray
		equals: #( #c #b #a )
]

{ #category : 'tests' }
LmGridLayoutTest >> testSquareGridHasAsManyColumnsAsRows [

	| result |
	result := self
		          resultOf: (LmGridLayout new
			           gap: 0;
			           yourself)
		          count: 9.
	self assert: (result boundsOfModel: 4) origin equals: 0 @ 10.
	self assert: (result boundsOfModel: 9) origin equals: 20 @ 20
]

{ #category : 'tests' }
LmGridLayoutTest >> testSquareGridRoundsColumnsUp [

	self assert: (LmGridLayout new columnCountFor: 10) equals: 4
]

{ #category : 'tests' }
LmGridLayoutTest >> testStartAlignmentPutsANodeAtTheTopLeftOfItsCell [

	self
		assert: (self boundsIn: (LmGridLayout new
			  horizontalAlignment: #start;
			  verticalAlignment: #start;
			  yourself)) origin
		equals: 0 @ 40
]
