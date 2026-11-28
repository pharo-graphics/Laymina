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
LmCircleLayoutTest >> scrambledRingWith: aLayout [
	"Answer the result of aLayout on a ring of twelve numbers whose nodes come in a scrambled order, edges drawn straight."

	| graph |
	graph := LmGraph new.
	graph nodes: #( 1 7 3 9 5 11 2 8 4 10 6 12 ) extent: [ :each | 10 @ 10 ].
	1 to: 12 do: [ :each | graph addEdgeFromModel: each toModel: each \\ 12 + 1 ].
	graph layout: aLayout.
	^ graph computeLayout
]

{ #category : 'tests' }
LmCircleLayoutTest >> testArcIsAsSmallAsTheGapsAllow [
	"On a half circle, three nodes are a quarter turn apart: their chords are the radius times the square root of two, which must be the diagonal of a node."

	| layout graph |
	layout := LmCircleLayout new
		          gap: 0;
		          sweepAngle: 180;
		          yourself.
	graph := LmGraph new.
	graph nodes: (1 to: 3) extent: [ :each | 10 @ 10 ].
	self assert: ((layout radiusFor: (LmLevel childrenOf: graph)) roundTo: 0.001) equals: 10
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
LmCircleLayoutTest >> testCenteredCircleReducesTheCrossingsOfItsRing [

	| graph |
	graph := LmGraph new.
	graph addNode: 0 extent: 10 @ 10.
	graph nodes: #( 1 7 3 9 5 11 2 8 4 10 6 12 ) extent: [ :each | 10 @ 10 ].
	1 to: 12 do: [ :each |
		graph addEdgeFromModel: each toModel: each \\ 12 + 1.
		graph addEdgeFromModel: 0 toModel: each ].
	graph layout: (LmCenteredCircleLayout new
		 nodeOrder: #fewerCrossings;
		 yourself).
	self assert: graph computeLayout metrics crossings equals: 0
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
LmCircleLayoutTest >> testFewerCrossingsOrderUntanglesAScrambledRing [

	self
		assert: (self scrambledRingWith: (LmCircleLayout new
			  nodeOrder: #fewerCrossings;
			  yourself)) metrics crossings
		equals: 0
]

{ #category : 'tests' }
LmCircleLayoutTest >> testFirstNodeIsAtTheTopByDefault [

	| result |
	result := self resultFor: 4 layout: LmCircleLayout new.
	self assert: (result boundsOfModel: 1) top equals: 0
]

{ #category : 'tests' }
LmCircleLayoutTest >> testGivenOrderKeepsTheOrderOfTheNodes [

	self assert: (self scrambledRingWith: LmCircleLayout new) metrics crossings > 0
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

{ #category : 'tests' }
LmCircleLayoutTest >> testSweepAngleSpreadsTheNodesOnAnArc [
	"Three nodes on a half circle from the right: the first and the last face each other, the middle one is at the bottom."

	| result first middle last |
	result := self resultFor: 3 layout: (LmCircleLayout new
		           startAngle: 0;
		           sweepAngle: 180;
		           yourself).
	first := (result boundsOfModel: 1) floatCenter.
	middle := (result boundsOfModel: 2) floatCenter.
	last := (result boundsOfModel: 3) floatCenter.
	self assert: (first y - last y) abs < 0.001.
	self assert: first x > last x.
	self assert: middle y > first y
]
