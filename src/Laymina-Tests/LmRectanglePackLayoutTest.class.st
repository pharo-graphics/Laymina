"
I check that `LmRectanglePackLayout` keeps the gap between nodes, fills most of its bounds, follows its aspect ratio and puts the largest node at the top-left corner.
"
Class {
	#name : 'LmRectanglePackLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmRectanglePackLayoutTest >> layOut: anArrayOfExtents with: aLayout [
	"Lay out with aLayout one node per extent, whose model is its index; answer the result."

	| graph |
	graph := LmGraph new.
	graph layout: aLayout.
	anArrayOfExtents doWithIndex: [ :extent :index | graph addNode: index extent: extent ].
	^ graph computeLayout
]

{ #category : 'helpers' }
LmRectanglePackLayoutTest >> mixedExtents [
	"Answer thirty extents of various widths and heights."

	^ (1 to: 30) collect: [ :each | 10 + (each * 7 \\ 40) @ (10 + (each * 13 \\ 30)) ]
]

{ #category : 'tests' }
LmRectanglePackLayoutTest >> testLargestNodeIsAtTheTopLeft [

	| result |
	result := self
		          layOut: {
			          (10 @ 10).
			          (40 @ 30).
			          (20 @ 20) }
		          with: LmRectanglePackLayout new.
	self assert: (result boundsOfModel: 2) origin equals: 0 @ 0
]

{ #category : 'tests' }
LmRectanglePackLayoutTest >> testNodesKeepTheGapBetweenThem [

	| result boxes |
	result := self layOut: self mixedExtents with: (LmRectanglePackLayout new
		           gap: 6;
		           yourself).
	boxes := (1 to: self mixedExtents size) collect: [ :each | (result boundsOfModel: each) expandBy: 2.9 ].
	boxes doWithIndex: [ :box :index | (boxes allButFirst: index) do: [ :other | self deny: (box intersects: other) ] ]
]

{ #category : 'tests' }
LmRectanglePackLayoutTest >> testPackingFillsMostOfItsBounds [

	| result nodesArea bounds |
	result := self layOut: self mixedExtents with: (LmRectanglePackLayout new
		           gap: 0;
		           yourself).
	nodesArea := self mixedExtents inject: 0 into: [ :sum :each | sum + (each x * each y) ].
	bounds := Rectangle merging: ((1 to: self mixedExtents size) collect: [ :each | result boundsOfModel: each ]).
	self assert: nodesArea / bounds area >= 0.75
]

{ #category : 'tests' }
LmRectanglePackLayoutTest >> testSquareAspectRatioGivesASquarePacking [

	| result |
	result := self layOut: (Array new: 36 withAll: 10 @ 10) with: (LmRectanglePackLayout new
		           gap: 0;
		           aspectRatio: 1;
		           yourself).
	self assert: result extent equals: 60 @ 60
]

{ #category : 'tests' }
LmRectanglePackLayoutTest >> testWideAspectRatioGivesAWidePacking [

	| result |
	result := self layOut: (Array new: 36 withAll: 10 @ 10) with: (LmRectanglePackLayout new
		           gap: 0;
		           aspectRatio: 4;
		           yourself).
	self assert: result extent equals: 120 @ 30
]
