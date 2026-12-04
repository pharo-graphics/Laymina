"
I check `LmRouteSegment`: where its route turns, and how moving it keeps the route orthogonal.
"
Class {
	#name : 'LmRouteSegmentTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'tests' }
LmRouteSegmentTest >> testLength [

	self assert: (LmRouteSegment instanceHorizontal length: #y) equals: 180
]

{ #category : 'tests' }
LmRouteSegmentTest >> testMoveStretchesTheNeighborSegments [

	| segment |
	segment := LmRouteSegment instanceHorizontal.
	segment moveTo: 35 across: #y.
	self assert: segment route equals: {
		(15 @ 20).
		(15 @ 35).
		(195 @ 35).
		(195 @ 20) }
]

{ #category : 'tests' }
LmRouteSegmentTest >> testTurnOfARouteEndingOnTheSegment [

	self
		assert: ((LmRouteSegment
			  route: {
				  (0 @ 0).
				  (0 @ 10).
				  (20 @ 10) }
			  index: 2) turn: #y)
		equals: -1
]

{ #category : 'tests' }
LmRouteSegmentTest >> testTurnOfAUShape [

	self assert: (LmRouteSegment instanceHorizontal turn: #y) equals: -2
]
