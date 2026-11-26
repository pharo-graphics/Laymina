"
I check `LmPointQuadTree`: mass aggregates, points on the far sides, coincident points, exact and approximated Barnes-Hut traversals, and points refused outside the bounds.
"
Class {
	#name : 'LmPointQuadTreeTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'tests - errors' }
LmPointQuadTreeTest >> testAddingAPointOutsideRaisesError [

	| tree |
	tree := LmPointQuadTree bounds: (0 @ 0 extent: 10 @ 10).
	self should: [ tree add: 50 @ 50 mass: 1 ] raise: SubscriptOutOfBounds
]

{ #category : 'tests' }
LmPointQuadTreeTest >> testAggregatesMassAndCenterOfMass [

	| tree |
	tree := self treeWith: {
		        (0 @ 0).
		        (10 @ 0).
		        (10 @ 10).
		        (0 @ 10) }.
	self assert: tree size equals: 4.
	self assert: tree mass equals: 4.
	self assert: tree centerOfMass equals: 5 @ 5
]

{ #category : 'tests' }
LmPointQuadTreeTest >> testCoincidentPointsShareALeaf [

	| tree count |
	tree := self treeWith: {
		        (1 @ 1).
		        (1 @ 1).
		        (1 @ 1) }.
	count := 0.
	tree bodiesDo: [ :point :mass | count := count + mass ].
	self assert: count equals: 3
]

{ #category : 'tests' }
LmPointQuadTreeTest >> testDistantGroupIsApproximatedAsOneBody [

	| tree calls mass |
	tree := self treeWith: {
		        (0 @ 0).
		        (1000 @ 1000).
		        (1001 @ 1000).
		        (1000 @ 1001).
		        (1001 @ 1001) }.
	calls := 0.
	mass := 0.
	tree approximationsAt: 0 @ 0 theta: 0.5 do: [ :center :each |
		calls := calls + 1.
		mass := mass + each ].
	self assert: mass equals: 4.
	self assert: calls < 4
]

{ #category : 'tests' }
LmPointQuadTreeTest >> testPointsOnTheFarSidesAreAccepted [

	| tree |
	tree := self treeWith: {
		        (0 @ 0).
		        (100 @ 50) }.
	self assert: tree size equals: 2
]

{ #category : 'tests' }
LmPointQuadTreeTest >> testThetaZeroVisitsEveryOtherPoint [

	| tree points visited |
	points := (1 to: 50) collect: [ :each | each @ (each * 13 \\ 37) ].
	tree := self treeWith: points.
	visited := 0.
	tree approximationsAt: points first theta: 0 do: [ :center :mass | visited := visited + mass ].
	self assert: visited equals: 49
]

{ #category : 'private' }
LmPointQuadTreeTest >> treeWith: aCollection [

	| tree |
	tree := LmPointQuadTree containing: aCollection.
	aCollection do: [ :each | tree add: each mass: 1 ].
	^ tree
]
