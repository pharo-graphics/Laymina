"
I check that `LmFocusLayout` puts its focus in the middle, every other node on the ring of its distance from the focus, edges taken both ways, and the nodes it cannot reach on an outer ring.
"
Class {
	#name : 'LmFocusLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmFocusLayoutTest >> distanceOf: aModel from: anotherModel in: aResult [

	^ (aResult boundsOfModel: aModel) floatCenter distanceTo: (aResult boundsOfModel: anotherModel) floatCenter
]

{ #category : 'tests - relaxation' }
LmFocusLayoutTest >> metricsOfLargeTreeWithSweeps: anInteger [

	| graph |
	graph := LmFocusLayout largeTreeSample graph.
	graph layout: (LmFocusLayout new
		 sweeps: anInteger;
		 yourself).
	^ graph computeLayout metrics
]

{ #category : 'private' }
LmFocusLayoutTest >> resultWith: aLayout [
	"f joined to a, b and c; a to x; x to y; u alone."

	| graph |
	graph := LmGraph new.
	#( #f #a #b #c #x #y #u ) do: [ :each | graph addNode: each extent: 10 @ 10 ].
	#( #( #f #a ) #( #b #f ) #( #f #c ) #( #x #a ) #( #x #y ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	graph layout: aLayout.
	^ graph computeLayout
]

{ #category : 'tests' }
LmFocusLayoutTest >> testAnotherFocusChangesTheRings [

	| result |
	result := self resultWith: (LmFocusLayout new
		           focus: #x;
		           yourself).
	self assert: (self distanceOf: #a from: #x in: result) closeTo: (self distanceOf: #y from: #x in: result).
	self assert: (self distanceOf: #f from: #x in: result) > (self distanceOf: #a from: #x in: result)
]

{ #category : 'tests' }
LmFocusLayoutTest >> testFirstNodeIsTheFocusByDefault [

	| result |
	result := self resultWith: LmFocusLayout new.
	self assert: (self distanceOf: #a from: #f in: result) closeTo: (self distanceOf: #c from: #f in: result).
	self assert: (self distanceOf: #x from: #f in: result) > (self distanceOf: #a from: #f in: result)
]

{ #category : 'tests' }
LmFocusLayoutTest >> testFocusIsInTheMiddleOfItsNeighbors [

	| result |
	result := self resultWith: (LmFocusLayout new
		           focus: #f;
		           yourself).
	self assert: (self distanceOf: #a from: #f in: result) closeTo: (self distanceOf: #b from: #f in: result).
	self assert: (self distanceOf: #a from: #f in: result) closeTo: (self distanceOf: #c from: #f in: result)
]

{ #category : 'tests - relaxation' }
LmFocusLayoutTest >> testRelaxationKeepsTheRings [
	"Nodes only turn around the focus: their distance from it stays, to within the rounding of the positions of both nodes."

	| graph before after distance |
	graph := LmFocusLayout largeTreeSample graph.
	graph layout: (LmFocusLayout new
		 sweeps: 0;
		 yourself).
	before := graph computeLayout.
	graph layout sweeps: 4.
	after := graph computeLayout.
	distance := [ :result :node | ((result boundsOf: node) center - (result boundsOf: graph nodes first) center) r ].
	graph nodes do: [ :each | self assert: ((distance value: after value: each) - (distance value: before value: each)) abs < 2 ]
]

{ #category : 'tests - relaxation' }
LmFocusLayoutTest >> testRelaxationRemovesTheCrossingsOfATree [

	self assert: (self metricsOfLargeTreeWithSweeps: 0) crossings > 0.
	self assert: (self metricsOfLargeTreeWithSweeps: 4) crossings equals: 0
]

{ #category : 'tests - relaxation' }
LmFocusLayoutTest >> testRelaxationShortensTheEdges [

	self assert: (self metricsOfLargeTreeWithSweeps: 4) edgeLength < (self metricsOfLargeTreeWithSweeps: 0) edgeLength
]

{ #category : 'tests' }
LmFocusLayoutTest >> testRingsFollowTheDistanceFromTheFocus [

	| result one two three |
	result := self resultWith: (LmFocusLayout new
		           focus: #f;
		           yourself).
	one := self distanceOf: #a from: #f in: result.
	two := self distanceOf: #x from: #f in: result.
	three := self distanceOf: #y from: #f in: result.
	self assert: one < two.
	self assert: two < three
]

{ #category : 'tests' }
LmFocusLayoutTest >> testUnreachableNodesGoOnTheOuterRing [

	| result |
	result := self resultWith: (LmFocusLayout new
		           focus: #f;
		           yourself).
	self assert: (self distanceOf: #u from: #f in: result) > (self distanceOf: #y from: #f in: result)
]
