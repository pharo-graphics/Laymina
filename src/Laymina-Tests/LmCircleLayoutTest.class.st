"
I check `LmCircleLayout`: nodes at the same distance from the center, the start angle, the radius leaving the gap, and the minimum radius.
"
Class {
	#name : 'LmCircleLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmCircleLayoutTest >> resultFor: aCount layout: aLayout [

	| graph |
	graph := LmGraph new.
	graph layout: aLayout.
	graph nodes: (1 to: aCount) extent: [ :each | 10 @ 10 ].
	^ graph computeLayout
]

{ #category : 'tests' }
LmCircleLayoutTest >> testBigNeighborsAmongSmallNodesDoNotOverlap [

	| graph result |
	graph := LmGraph new.
	graph nodes: (1 to: 12) extent: [ :each |
		each <= 2
			ifTrue: [ 120 @ 120 ]
			ifFalse: [ 4 @ 4 ] ].
	graph layout: LmCircleLayout new.
	result := graph computeLayout.
	self deny: ((result boundsOfModel: 1) intersects: (result boundsOfModel: 2))
]

{ #category : 'tests' }
LmCircleLayoutTest >> testFewNodesDoNotOverlap [

	| graph result |
	graph := LmGraph new.
	graph nodes: (1 to: 3) extent: [ :each | 40 @ 40 ].
	graph layout: (LmCircleLayout new
		 gap: 0;
		 yourself).
	result := graph computeLayout.
	self assert: ((result boundsOfModel: 1) floatCenter distanceTo: (result boundsOfModel: 2) floatCenter) >= ((40 @ 40) r - 0.001)
]

{ #category : 'tests' }
LmCircleLayoutTest >> testFirstNodeIsAtTheTopByDefault [

	| result |
	result := self resultFor: 4 layout: LmCircleLayout new.
	self assert: (result boundsOfModel: 1) top equals: 0
]

{ #category : 'tests' }
LmCircleLayoutTest >> testMinimumRadiusWins [

	| result |
	result := self resultFor: 2 layout: (LmCircleLayout new
		           minimumRadius: 100;
		           yourself).
	self assert: (result extent x - 10) abs < 0.001.
	self assert: (result extent y - 210) abs < 0.001
]

{ #category : 'tests' }
LmCircleLayoutTest >> testNodesAreAtTheSameDistanceFromTheCenter [

	| result center distances |
	result := self resultFor: 6 layout: LmCircleLayout new.
	center := result bounds floatCenter.
	distances := (1 to: 6) collect: [ :each | (result boundsOfModel: each) floatCenter distanceTo: center ].
	self assert: distances max - distances min < 0.001
]

{ #category : 'tests' }
LmCircleLayoutTest >> testRadiusLeavesTheGapBetweenNodes [

	| layout graph |
	layout := LmCircleLayout new
		          gap: 0;
		          yourself.
	graph := LmGraph new.
	graph nodes: (1 to: 4) extent: [ :each | 10 @ 10 ].
	self assert: ((layout radiusFor: (LmLevel childrenOf: graph)) roundTo: 0.001) equals: 10
]
