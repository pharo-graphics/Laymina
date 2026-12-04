"
I check what `LmEdgeRoute` derives from its points, such as the direction in which it reaches its end.
"
Class {
	#name : 'LmEdgeRouteTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'tests - curves' }
LmEdgeRouteTest >> curvedRouteThrough: anArray [

	^ (self routeThrough: anArray)
		  curved: true;
		  yourself
]

{ #category : 'helpers' }
LmEdgeRouteTest >> routeThrough: aCollectionOfPoints [

	| graph |
	graph := LmGraph new.
	graph nodes: #( #a #b ) extent: [ :each | 1 @ 1 ].
	graph addEdgeFromModel: #a toModel: #b.
	^ LmEdgeRoute edge: graph edges first points: aCollectionOfPoints container: graph
]

{ #category : 'tests - curves' }
LmEdgeRouteTest >> testARouteIsNotCurvedByDefault [

	| route |
	route := self routeThrough: {
		         (0 @ 0).
		         (10 @ 10) }.
	self deny: route isCurved.
	self assert: route drawnPoints equals: route points
]

{ #category : 'tests - labels' }
LmEdgeRouteTest >> testARouteWithoutLabelHasNoLabelBounds [

	self assert: (self routeThrough: {
		 (0 @ 0).
		 (10 @ 40) }) labelBounds isNil
]

{ #category : 'tests - curves' }
LmEdgeRouteTest >> testATwoPointCurvedRouteStaysStraight [

	| route |
	route := self curvedRouteThrough: {
		         (0 @ 0).
		         (10 @ 10) }.
	self assert: route drawnPoints equals: route points
]

{ #category : 'tests - curves' }
LmEdgeRouteTest >> testCurvesAreSmoothAtTheirJoins [

	| route curves incoming outgoing |
	route := self curvedRouteThrough: {
		         (0 @ 0).
		         (10 @ 40).
		         (30 @ 80) }.
	curves := route curves.
	incoming := curves first last - curves first third.
	outgoing := curves second second - curves second first.
	self assert: (incoming crossProduct: outgoing) abs < 0.0001.
	self assert: (incoming dotProduct: outgoing) > 0
]

{ #category : 'tests - curves' }
LmEdgeRouteTest >> testCurvesJoinEveryPoint [

	| route curves |
	route := self curvedRouteThrough: {
		         (0 @ 0).
		         (10 @ 40).
		         (30 @ 80).
		         (30 @ 120) }.
	curves := route curves.
	self assert: curves size equals: 3.
	curves doWithIndex: [ :each :index |
		self assert: each first equals: (route points at: index).
		self assert: each last equals: (route points at: index + 1) ]
]

{ #category : 'tests - curves' }
LmEdgeRouteTest >> testDrawnPointsFollowTheCurveFromEndToEnd [

	| route drawn |
	route := self curvedRouteThrough: {
		         (0 @ 0).
		         (10 @ 40).
		         (30 @ 80) }.
	drawn := route drawnPoints.
	self assert: drawn size > route points size.
	self assert: drawn first equals: route points first.
	self assert: drawn last equals: route points last.
	self assert: (drawn includes: 10 @ 40)
]

{ #category : 'tests' }
LmEdgeRouteTest >> testEndDirectionFollowsTheLastSegment [

	self
		assert: (self routeThrough: {
			 (0 @ 0).
			 (10 @ 0).
			 (10 @ 20) }) endDirection
		equals: 0 @ 1
]

{ #category : 'tests' }
LmEdgeRouteTest >> testEndDirectionHasLengthOne [

	self
		assert: (self routeThrough: {
			 (0 @ 0).
			 (30 @ 40) }) endDirection
		equals: 0.6 @ 0.8
]

{ #category : 'tests' }
LmEdgeRouteTest >> testEndDirectionOfARouteWithoutLengthIsZero [

	self
		assert: (self routeThrough: {
			 (5 @ 5).
			 (5 @ 5) }) endDirection
		equals: 0 @ 0
]

{ #category : 'tests' }
LmEdgeRouteTest >> testEndDirectionSkipsAnEmptyLastSegment [

	self
		assert: (self routeThrough: {
			 (0 @ 0).
			 (0 @ 10).
			 (0 @ 10) }) endDirection
		equals: 0 @ 1
]

{ #category : 'tests - labels' }
LmEdgeRouteTest >> testLabelBoundsAreCenteredOnTheLabelCenter [

	| route |
	route := self routeThrough: {
		         (0 @ 0).
		         (10 @ 40).
		         (30 @ 80) }.
	route edge labelExtent: 30 @ 10.
	self assert: route labelBounds equals: (-5 @ 35 extent: 30 @ 10)
]

{ #category : 'tests - labels' }
LmEdgeRouteTest >> testLabelCenterIsMidwayOnTheMiddleSegmentOfAnEvenRoute [

	self
		assert: (self routeThrough: {
			 (0 @ 0).
			 (10 @ 40).
			 (30 @ 80).
			 (30 @ 120) }) labelCenter
		equals: 20 @ 60.
	self
		assert: (self routeThrough: {
			 (0 @ 0).
			 (10 @ 40) }) labelCenter
		equals: 5 @ 20
]

{ #category : 'tests - labels' }
LmEdgeRouteTest >> testLabelCenterIsTheMiddlePointOfAnOddRoute [

	self
		assert: (self routeThrough: {
			 (0 @ 0).
			 (10 @ 40).
			 (30 @ 80) }) labelCenter
		equals: 10 @ 40
]
