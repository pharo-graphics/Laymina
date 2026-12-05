"
I check `LmRingPacking`: angles stay at their targets when they have room, crowded ones spread around their mean keeping their separations, the ring is cut at its widest gap so that targets on both sides of pi stay together, and the last angle keeps its separation before the first one around the circle.
"
Class {
	#name : 'LmRingPackingTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'tests' }
LmRingPackingTest >> testAnglesWithRoomStayAtTheirTargets [

	self assert: (LmRingPacking pack: #( 0 1 2 ) separations: #( 0.5 0.5 0.5 )) equals: #( 0 1 2 )
]

{ #category : 'tests' }
LmRingPackingTest >> testCrowdedAnglesSpreadAroundTheirMean [

	| angles |
	angles := LmRingPacking pack: #( 0 0.1 0.2 0.3 ) separations: #( 0.5 0.5 0.5 0.5 ).
	angles overlappingPairsDo: [ :a :b | self assert: b - a closeTo: 0.5 ].
	self assert: (angles inject: 0 into: [ :sum :each | sum + each ]) / 4 closeTo: 0.15
]

{ #category : 'tests' }
LmRingPackingTest >> testIncreasingFitPoolsRunsGoingDown [

	self assert: (LmRingPacking increasingFit: #( 1 3 2 4 )) equals: {
		1.
		(5 / 2).
		(5 / 2).
		4 }
]

{ #category : 'tests' }
LmRingPackingTest >> testLastAngleKeepsItsSeparationBeforeTheFirst [

	| angles |
	angles := LmRingPacking pack: #( 0 1 2 3 4 5 ) separations: (Array new: 6 withAll: 1).
	self assert: angles first + (2 * Float pi) - angles last >= (1 - 1.0e-9)
]

{ #category : 'tests' }
LmRingPackingTest >> testTargetsAcrossPiStayTogether [

	| angles |
	angles := LmRingPacking pack: { -3.1. -3.0. 3.0. 3.1 } separations: #( 0.3 0.3 0.3 0.3 ).
	self assert: (angles at: 3) closeTo: Float pi - 0.45.
	self assert: angles first closeTo: Float pi + 0.15
]
