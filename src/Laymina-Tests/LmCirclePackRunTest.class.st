"
I test `LmCirclePackRun`: packing (touching, no overlap, density above half the disk, as with d3) and the smallest enclosing circle. Random radii come from a seeded `Random`, so every run sees the same circles.
"
Class {
	#name : 'LmCirclePackRunTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmCirclePackRunTest >> assertEnclosed: aRun radii: anArray [

	aRun centers
		with: anArray
		do: [ :center :radius | self assert: (center distanceTo: aRun enclosingCenter) + radius <= (aRun enclosingRadius + 0.001) ]
]

{ #category : 'helpers' }
LmCirclePackRunTest >> assertNoOverlapIn: aRun radii: anArray [

	| centers |
	centers := aRun centers.
	1 to: centers size do: [ :i |
		i + 1 to: centers size do: [ :j |
		self assert: ((centers at: i) distanceTo: (centers at: j)) >= ((anArray at: i) + (anArray at: j) - 0.001) ] ]
]

{ #category : 'helpers' }
LmCirclePackRunTest >> radii: aNumber [
	"Answer aNumber radii between 5 and 35, always the same."

	| random |
	random := Random seed: 7.
	^ (1 to: aNumber) collect: [ :each | 5 + (random next * 30) ]
]

{ #category : 'tests' }
LmCirclePackRunTest >> testEnclosingCircleOfPlacedCirclesTouchesTheOutermost [

	| run |
	run := LmCirclePackRun
		       centers: {
			       (0 @ 0).
			       (100 @ 0).
			       (50 @ 10) }
		       radii: #( 10 20 5 ).
	self assert: run enclosingRadius closeTo: 65.
	self assert: run enclosingCenter closeTo: 55 @ 0
]

{ #category : 'tests' }
LmCirclePackRunTest >> testManyCirclesAreEnclosed [

	| radii |
	radii := self radii: 200.
	self assertEnclosed: (LmCirclePackRun radii: radii) radii: radii
]

{ #category : 'tests' }
LmCirclePackRunTest >> testManyCirclesDoNotOverlap [

	| radii |
	radii := self radii: 200.
	self assertNoOverlapIn: (LmCirclePackRun radii: radii) radii: radii
]

{ #category : 'tests' }
LmCirclePackRunTest >> testOneCircleIsItsOwnEnclosingCircle [

	| run |
	run := LmCirclePackRun radii: #( 12 ).
	self assert: run centers equals: { (0 @ 0) }.
	self assert: run enclosingCenter equals: 0 @ 0.
	self assert: run enclosingRadius equals: 12
]

{ #category : 'tests' }
LmCirclePackRunTest >> testPackingIsDense [
	"The circles cover more than half of their enclosing disk, as with d3."

	| radii run |
	radii := self radii: 100.
	run := LmCirclePackRun radii: radii.
	self assert: (radii inject: 0 into: [ :sum :each | sum + each squared ]) / run enclosingRadius squared > 0.5
]

{ #category : 'tests' }
LmCirclePackRunTest >> testThreeEqualCirclesTouchEachOther [

	| centers |
	centers := (LmCirclePackRun radii: #( 10 10 10 )) centers.
	self assert: (centers first distanceTo: centers second) closeTo: 20.
	self assert: (centers second distanceTo: centers third) closeTo: 20.
	self assert: (centers first distanceTo: centers third) closeTo: 20
]

{ #category : 'tests' }
LmCirclePackRunTest >> testTwoCirclesTouchAndTheirEnclosingCircleHasTheSumOfTheirRadii [

	| run |
	run := LmCirclePackRun radii: #( 10 30 ).
	self assert: (run centers first distanceTo: run centers second) closeTo: 40.
	self assert: run enclosingRadius closeTo: 40
]
