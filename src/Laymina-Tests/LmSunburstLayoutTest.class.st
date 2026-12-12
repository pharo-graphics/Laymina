"
I test `LmSunburstLayout` and `LmArc`, the ring sector it gives each node: the center disk, angles proportional to leaf weights within the parent's angle, both ring sizings (fitted with equal areas, constant width), counterclockwise turning, arcs and their boxes in the result, and point searches of `LmLayoutResult` following the arcs.
Most tests lay out the Collection part of `LmPartitionLayout collectionBoxes` (9 classes, 4 levels, each leaf weighing 1).
"
Class {
	#name : 'LmSunburstLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmSunburstLayoutTest >> arcOf: aSymbol in: aResult [

	^ aResult arcOf: (aResult graph nodeFor: aSymbol)
]

{ #category : 'helpers' }
LmSunburstLayoutTest >> resultWith: aLayout [

	| boxes graph |
	boxes := Dictionary newFrom: LmPartitionLayout collectionBoxes.
	graph := LmGraph new.
	graph nodes: #( #Collection ) extent: [ :each | 10 @ 10 ] children: [ :each | boxes at: each ifAbsent: [ #(  ) ] ].
	graph layout: aLayout.
	^ graph computeLayout
]

{ #category : 'tests' }
LmSunburstLayoutTest >> testAnglesAreProportionalToLeafWeightsWithinTheParent [

	| result sequenceable hashed ordered arrayed |
	result := self resultWith: LmSunburstLayout new.
	sequenceable := self arcOf: #SequenceableCollection in: result.
	hashed := self arcOf: #HashedCollection in: result.
	"3 leaves below SequenceableCollection, 2 below HashedCollection."
	self assert: sequenceable sweep closeTo: 360 * 3 / 5.
	self assert: hashed startAngle closeTo: sequenceable endAngle.
	ordered := self arcOf: #OrderedCollection in: result.
	arrayed := self arcOf: #ArrayedCollection in: result.
	self assert: ordered startAngle closeTo: sequenceable startAngle.
	self assert: arrayed endAngle closeTo: sequenceable endAngle
]

{ #category : 'tests' }
LmSunburstLayoutTest >> testArcBoundsAndContainment [

	| arc |
	arc := LmArc instanceQuarter.
	self assert: arc bounds equals: (100 @ 100 corner: 200 @ 200).
	self assert: (arc containsPoint: 170 @ 170).
	self deny: (arc containsPoint: 110 @ 110).
	self deny: (arc containsPoint: 30 @ 100).
	self assert: ((LmArc
		  center: 0 @ 0
		  innerRadius: 0
		  outerRadius: 10
		  startAngle: 350
		  endAngle: 370) containsPoint: 5 @ 0)
]

{ #category : 'tests' }
LmSunburstLayoutTest >> testBoundsAreTheBoxesOfTheArcs [

	| result |
	result := self resultWith: LmSunburstLayout new.
	result graph allChildrenDo: [ :each |
		self assert: ((result absoluteBoundsOf: each) origin closeTo: (result arcOf: each) bounds origin).
		self assert: ((result absoluteBoundsOf: each) corner closeTo: (result arcOf: each) bounds corner) ]
]

{ #category : 'tests' }
LmSunburstLayoutTest >> testConstantWidthRingsGrowWithTheDepth [
	"A center of 50, then rings 25 wide, each after a gap of 5."

	| result ring1 ring2 |
	result := self resultWith: (LmSunburstLayout new
		           ringWidth: 25;
		           centerWidth: 50;
		           ringGap: 5;
		           yourself).
	self assert: (self arcOf: #Collection in: result) outerRadius equals: 50.
	ring1 := self arcOf: #SequenceableCollection in: result.
	ring2 := self arcOf: #ArrayedCollection in: result.
	self assert: ring1 innerRadius equals: 55.
	self assert: ring1 outerRadius equals: 80.
	self assert: ring2 innerRadius equals: 85.
	self assert: result extent equals: (2 * (self arcOf: #String in: result) outerRadius) asPoint
]

{ #category : 'tests' }
LmSunburstLayoutTest >> testCounterclockwiseMirrorsTheAngles [

	| clockwise counterclockwise |
	clockwise := self arcOf: #SequenceableCollection in: (self resultWith: LmSunburstLayout new).
	counterclockwise := self arcOf: #SequenceableCollection in: (self resultWith: (LmSunburstLayout new
		                      clockwise: false;
		                      yourself)).
	self assert: counterclockwise startAngle closeTo: clockwise endAngle negated.
	self assert: counterclockwise endAngle closeTo: clockwise startAngle negated
]

{ #category : 'tests' }
LmSunburstLayoutTest >> testFittedRingsHaveEqualAreas [

	| result areas |
	result := self resultWith: (LmSunburstLayout new
		           ringGap: 0;
		           yourself).
	areas := #( #Collection #SequenceableCollection #ArrayedCollection #String ) collect: [ :each |
		         | arc |
		         arc := self arcOf: each in: result.
		         arc outerRadius squared - arc innerRadius squared ].
	areas do: [ :each | self assert: each closeTo: areas first ].
	self assert: (self arcOf: #String in: result) outerRadius closeTo: 250
]

{ #category : 'tests' }
LmSunburstLayoutTest >> testPlaceIsRefused [

	self should: [ LmSunburstLayout new place: nil ] raise: Error
]

{ #category : 'tests' }
LmSunburstLayoutTest >> testPointSearchesFollowTheArcs [

	| result arc |
	result := self resultWith: LmSunburstLayout new.
	arc := self arcOf: #HashedCollection in: result.
	self assert: (result nodeAt: arc centroid ifNone: [ nil ]) model equals: #HashedCollection.
	self assert: (result nodeAt: 250 @ 250 ifNone: [ nil ]) model equals: #Collection.
	self assert: (result nodeAt: 2 @ 2 ifNone: [ #none ]) equals: #none
]

{ #category : 'tests' }
LmSunburstLayoutTest >> testSeveralRootsMakeTheFirstRingAroundAHole [

	| graph result |
	graph := LmGraph new.
	graph nodes: #( #a #b ) extent: [ :each | 10 @ 10 ] children: [ :each | #(  ) ].
	graph layout: LmSunburstLayout new.
	result := graph computeLayout.
	self assert: (result arcOf: (graph nodeFor: #a)) innerRadius > 0.
	self assert: (result arcOf: (graph nodeFor: #a)) sweep closeTo: 180
]

{ #category : 'tests' }
LmSunburstLayoutTest >> testSingleRootIsTheCenterDisk [

	| result arc |
	result := self resultWith: LmSunburstLayout new.
	arc := self arcOf: #Collection in: result.
	self assert: arc innerRadius equals: 0.
	self assert: arc isFullTurn.
	self assert: arc center equals: 250 @ 250.
	self assert: result extent equals: 500 @ 500
]
