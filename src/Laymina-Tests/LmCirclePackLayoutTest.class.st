"
I test `LmCirclePackLayout` through `LmGraph>>computeLayout`: sizes of leaves, gap between siblings, containers as circles around their children and padding, weights, and what the engine and the router do with circles (`LmLayoutResult>>isCircle:`, picking, edge ends). setUp builds an empty graph laid out by a circle packing. Bloc drawing is covered by `LmBlocGraphBuilderTest>>testCirclePackNodesAreDrawnAsCircles`. Centers are read with `floatCenter`: `Rectangle>>center` rounds.
"
Class {
	#name : 'LmCirclePackLayoutTest',
	#superclass : 'TestCase',
	#instVars : [
		'graph'
	],
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'running' }
LmCirclePackLayoutTest >> setUp [

	super setUp.
	graph := LmGraph new.
	graph layout: LmCirclePackLayout new
]

{ #category : 'tests' }
LmCirclePackLayoutTest >> testAContainerIsTheCircleAroundItsChildrenAndItsPadding [

	| box children result radius center |
	box := graph addNode: #box extent: 0 @ 0.
	box padding: 10.
	children := (1 to: 7) collect: [ :each | graph addNode: each extent: 20 @ (each * 4) in: box ].
	result := graph computeLayout.
	self assert: (result boundsOf: box) width closeTo: (result boundsOf: box) height.
	self assert: (result isCircle: box).
	radius := (result boundsOf: box) width / 2.
	center := (result boundsOf: box) extent / 2.
	children do: [ :each |
		self assert:
			((result boundsOf: each) floatCenter distanceTo: center) + ((result boundsOf: each) width / 2) <= (radius - 10 + 0.001) ]
]

{ #category : 'tests' }
LmCirclePackLayoutTest >> testALeafIsTheCircleAroundItsBox [

	| node result |
	node := graph addNode: #a extent: 30 @ 40.
	result := graph computeLayout.
	self assert: (result boundsOf: node) extent equals: 50 @ 50.
	self assert: (result isCircle: node)
]

{ #category : 'tests' }
LmCirclePackLayoutTest >> testEdgesEndOnTheCircles [

	| a b route result |
	a := graph addNode: #a extent: 30 @ 40.
	b := graph addNode: #b extent: 30 @ 40.
	graph addEdgeFrom: a to: b.
	result := graph computeLayout.
	route := result routeOf: graph edges first.
	self assert: (route points first distanceTo: (result absoluteBoundsOf: a) floatCenter) closeTo: 25.
	self assert: (route points last distanceTo: (result absoluteBoundsOf: b) floatCenter) closeTo: 25
]

{ #category : 'tests' }
LmCirclePackLayoutTest >> testNodesOfOtherLayoutsAreNotCircles [

	| node |
	graph layout: LmGridLayout new.
	node := graph addNode: #a extent: 30 @ 40.
	self deny: (graph computeLayout isCircle: node)
]

{ #category : 'tests' }
LmCirclePackLayoutTest >> testOnlyTheCircleOfANodeHoldsItsPoints [

	| node result bounds |
	node := graph addNode: #a extent: 30 @ 40.
	result := graph computeLayout.
	bounds := result absoluteBoundsOf: node.
	self assert: (result nodesAt: bounds floatCenter) asArray equals: { node }.
	self assertEmpty: (result nodesAt: bounds origin + 2)
]

{ #category : 'tests' }
LmCirclePackLayoutTest >> testSiblingsAreGapApart [

	| nodes result |
	graph layout gap: 6.
	nodes := (1 to: 12) collect: [ :each | graph addNode: each extent: each * 5 @ 20 ].
	result := graph computeLayout.
	nodes do: [ :a |
		nodes do: [ :b |
			a == b ifFalse: [
				| boundsA boundsB |
				boundsA := result boundsOf: a.
				boundsB := result boundsOf: b.
				self assert: (boundsA floatCenter distanceTo: boundsB floatCenter) >= (boundsA width + boundsB width / 2 + 6 - 0.001) ] ] ]
]

{ #category : 'tests' }
LmCirclePackLayoutTest >> testTheOutermostChildTouchesThePaddingOfItsContainer [

	| box children result radius center |
	box := graph addNode: #box extent: 0 @ 0.
	box padding: 10.
	children := (1 to: 7) collect: [ :each | graph addNode: each extent: 20 @ (each * 4) in: box ].
	result := graph computeLayout.
	radius := (result boundsOf: box) width / 2.
	center := (result boundsOf: box) extent / 2.
	self
		assert: (children
			 inject: 0
			 into: [ :max :each | max max: ((result boundsOf: each) floatCenter distanceTo: center) + ((result boundsOf: each) width / 2) ])
		closeTo: radius - 10
]

{ #category : 'tests' }
LmCirclePackLayoutTest >> testWeightGivesLeavesAnAreaProportionalToIt [

	| small large result |
	graph layout
		weight: [ :model | model ];
		weightScale: 2.
	small := graph addNode: 4 extent: 10 @ 10.
	large := graph addNode: 16 extent: 10 @ 10.
	result := graph computeLayout.
	self assert: (result boundsOf: small) width closeTo: 8.
	self assert: (result boundsOf: large) width closeTo: 16
]
