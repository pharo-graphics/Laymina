"
I check that `LmOverlapRemovalLayout` leaves no two nodes overlapping, keeps the left-to-right and top-to-bottom order of the nodes its layout placed, keeps its gap between nodes it moved, and leaves alone a placement without overlap.
"
Class {
	#name : 'LmOverlapRemovalLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmOverlapRemovalLayoutTest >> boundsIn: aResult [

	^ #( #a #b #c #d #e ) collect: [ :each | aResult boundsOfModel: each ]
]

{ #category : 'private' }
LmOverlapRemovalLayoutTest >> crowdedGrid [
	"A grid whose cells overlap: nodes 40 @ 30 placed 10 apart."

	^ LmGridLayout new
		  columns: 3;
		  horizontalGap: -30;
		  verticalGap: -20;
		  yourself
]

{ #category : 'private' }
LmOverlapRemovalLayoutTest >> resultOf: aLayout [
	"Five nodes 40 @ 30 at the same place, or nearly, as a grid of gap -30 gives them."

	| graph |
	graph := LmGraph new.
	graph nodes: #( #a #b #c #d #e ) extent: [ :each | 40 @ 30 ].
	graph layout: aLayout.
	^ graph computeLayout
]

{ #category : 'private' }
LmOverlapRemovalLayoutTest >> sparseGrid [
	"A grid whose cells are 100 apart."

	^ LmGridLayout new
		  columns: 3;
		  horizontalGap: 100;
		  verticalGap: 100;
		  yourself
]

{ #category : 'tests' }
LmOverlapRemovalLayoutTest >> testAPlacementWithoutOverlapIsUnchanged [

	| before after |
	before := self boundsIn: (self resultOf: LmGridLayout new).
	after := self boundsIn: (self resultOf: (LmOverlapRemovalLayout new
		           layout: LmGridLayout new;
		           yourself)).
	self assert: after equals: before
]

{ #category : 'tests' }
LmOverlapRemovalLayoutTest >> testCompactionClosesEmptySpace [
	"A sparse grid, its cells 100 apart, becomes a grid whose cells are gap apart."

	| boxes |
	boxes := self boundsIn: (self resultOf: (LmOverlapRemovalLayout new
		           layout: self sparseGrid;
		           gap: 10;
		           compacts: true;
		           yourself)).
	self assert: boxes second left - boxes first right equals: 10.
	self assert: boxes third left - boxes second right equals: 10.
	self assert: boxes fourth top - boxes first bottom equals: 10.
	self assert: boxes fourth left equals: boxes first left
]

{ #category : 'tests' }
LmOverlapRemovalLayoutTest >> testCompactionKeepsTheGap [

	| boxes |
	boxes := self boundsIn: (self resultOf: (LmOverlapRemovalLayout new
		           layout: self crowdedGrid;
		           gap: 10;
		           compacts: true;
		           yourself)).
	1 to: boxes size do: [ :i |
	i + 1 to: boxes size do: [ :j | self deny: (((boxes at: i) expandBy: 4.9) intersects: (boxes at: j)) ] ]
]

{ #category : 'tests' }
LmOverlapRemovalLayoutTest >> testCompactionKeepsTheOrderOfNeighbors [
	"Of two nodes facing each other along an axis, the one before stays before."

	| before after |
	before := self boundsIn: (self resultOf: self sparseGrid).
	after := self boundsIn: (self resultOf: (LmOverlapRemovalLayout new
		           layout: self sparseGrid;
		           compacts: true;
		           yourself)).
	1 to: before size do: [ :i |
		1 to: before size do: [ :j |
			((before at: i) top = (before at: j) top and: [ (before at: i) left < (before at: j) left ]) ifTrue: [
				self assert: (after at: i) left < (after at: j) left ].
			((before at: i) left = (before at: j) left and: [ (before at: i) top < (before at: j) top ]) ifTrue: [
				self assert: (after at: i) top < (after at: j) top ] ] ]
]

{ #category : 'tests' }
LmOverlapRemovalLayoutTest >> testNoNodesOverlap [

	| boxes |
	boxes := self boundsIn: (self resultOf: (LmOverlapRemovalLayout new
		           layout: self crowdedGrid;
		           yourself)).
	1 to: boxes size do: [ :i | i + 1 to: boxes size do: [ :j | self deny: ((boxes at: i) intersects: (boxes at: j)) ] ]
]

{ #category : 'tests' }
LmOverlapRemovalLayoutTest >> testOrderIsKept [
	"Nodes only move right or down, and of two nodes that overlapped, the one left of (or above) the other stays so."

	| before after |
	before := self boundsIn: (self resultOf: self crowdedGrid).
	after := self boundsIn: (self resultOf: (LmOverlapRemovalLayout new
		           layout: self crowdedGrid;
		           yourself)).
	1 to: before size do: [ :i |
		self assert: (after at: i) left >= (before at: i) left.
		self assert: (after at: i) top >= (before at: i) top.
		1 to: before size do: [ :j |
			((before at: i) intersects: (before at: j)) ifTrue: [
				(before at: i) left < (before at: j) left ifTrue: [ self assert: (after at: i) left <= (after at: j) left ].
				(before at: i) top < (before at: j) top ifTrue: [ self assert: (after at: i) top <= (after at: j) top ] ] ] ]
]

{ #category : 'tests' }
LmOverlapRemovalLayoutTest >> testSeparatedNodesKeepTheGap [

	| boxes |
	boxes := self boundsIn: (self resultOf: (LmOverlapRemovalLayout new
		           layout: self crowdedGrid;
		           gap: 10;
		           yourself)).
	1 to: boxes size do: [ :i |
	i + 1 to: boxes size do: [ :j | self deny: (((boxes at: i) expandBy: 4.9) intersects: (boxes at: j)) ] ]
]

{ #category : 'tests' }
LmOverlapRemovalLayoutTest >> testTheLayoutAloneOverlaps [

	| boxes |
	boxes := self boundsIn: (self resultOf: self crowdedGrid).
	self assert: (boxes first intersects: boxes second)
]

{ #category : 'tests' }
LmOverlapRemovalLayoutTest >> testWithoutCompactionEmptySpaceStays [

	| before after |
	before := self boundsIn: (self resultOf: self sparseGrid).
	after := self boundsIn: (self resultOf: (LmOverlapRemovalLayout new
		           layout: self sparseGrid;
		           yourself)).
	self assert: after equals: before
]
