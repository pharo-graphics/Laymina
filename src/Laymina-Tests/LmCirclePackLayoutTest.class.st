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

{ #category : 'tests' }
LmCirclePackLayoutTest >> addGrowingNodes [
	"Add eight leaves, smallest first, and answer them."

	^ (1 to: 8) collect: [ :each | graph addNode: each extent: each * 6 @ (each * 6) ]
]

{ #category : 'tests - top down' }
LmCirclePackLayoutTest >> addTwoWeightedPackages [
	"Add two containers, #big holding four leaves of weight 4 and #small two leaves of weight 1, each leaf model an association from its name to its weight, laid out top-down in 200@200."

	| big small |
	graph layout
		weight: [ :model | model value ];
		extent: 200 @ 200.
	big := graph addNode: #big extent: 0 @ 0.
	small := graph addNode: #small extent: 0 @ 0.
	#( #b1 #b2 #b3 #b4 ) do: [ :each | graph addNode: each -> 4 extent: 10 @ 10 in: big ].
	#( #s1 #s2 ) do: [ :each | graph addNode: each -> 1 extent: 10 @ 10 in: small ]
]

{ #category : 'tests - routing' }
LmCirclePackLayoutTest >> assertParallelEdgesEndOnTheCirclesWith: aRouter [

	| a b result |
	a := graph addNode: #a extent: 30 @ 30.
	b := graph addNode: #b extent: 30 @ 30.
	graph addEdgeFrom: a to: b.
	graph addEdgeFrom: a to: b.
	graph router: aRouter.
	result := graph computeLayout.
	graph edges do: [ :each |
		| points |
		points := (result routeOf: each) points.
		self assert: (points first distanceTo: (result absoluteBoundsOf: a) floatCenter) closeTo: (result absoluteBoundsOf: a) width / 2.
		self assert: (points last distanceTo: (result absoluteBoundsOf: b) floatCenter) closeTo: (result absoluteBoundsOf: b) width / 2 ]
]

{ #category : 'tests' }
LmCirclePackLayoutTest >> assertTouching: aNode and: anotherNode in: aResult [

	| a b |
	a := aResult boundsOf: aNode.
	b := aResult boundsOf: anotherNode.
	self assert: (a floatCenter distanceTo: b floatCenter) closeTo: a width + b width / 2 + graph layout gap
]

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
LmCirclePackLayoutTest >> testGivenOrderPacksTheFirstNodesFirst [

	| nodes |
	nodes := self addGrowingNodes.
	self assertTouching: nodes first and: nodes second in: graph computeLayout
]

{ #category : 'tests' }
LmCirclePackLayoutTest >> testLargestFirstIsSmallerThanGivenOrderWithSmallestFirst [

	| given largest |
	self addGrowingNodes.
	given := graph computeLayout extent.
	graph layout order: #largestFirst.
	largest := graph computeLayout extent.
	self assert: largest x < given x
]

{ #category : 'tests' }
LmCirclePackLayoutTest >> testLargestFirstPacksTheLargestNodesFirst [

	| nodes |
	graph layout order: #largestFirst.
	nodes := self addGrowingNodes.
	self assertTouching: nodes last and: (nodes at: nodes size - 1) in: graph computeLayout
]

{ #category : 'tests - routing' }
LmCirclePackLayoutTest >> testLinkEdgesEndOnTheCircles [

	self assertParallelEdgesEndOnTheCirclesWith: LmLinkRouter new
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
LmCirclePackLayoutTest >> testOrderIsGivenByDefault [

	self assert: LmCirclePackLayout new order equals: #given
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

{ #category : 'tests - routing' }
LmCirclePackLayoutTest >> testSpreadParallelEdgesEndOnTheCircles [

	self assertParallelEdgesEndOnTheCirclesWith: (LmStraightRouter new
		 parallelEnds: #spread;
		 yourself)
]

{ #category : 'tests - routing' }
LmCirclePackLayoutTest >> testTaxiEdgesEndOnTheCircles [

	self assertParallelEdgesEndOnTheCirclesWith: LmTaxiRouter new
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

{ #category : 'tests - top down' }
LmCirclePackLayoutTest >> testWithAnExtentEveryNodeIsACircleInsideItsParent [

	| result |
	self addTwoWeightedPackages.
	result := graph computeLayout.
	graph nodes do: [ :each |
		self assert: (result isCircle: each).
		each parent == graph ifFalse: [
			| radius |
			radius := (result boundsOf: each parent) width / 2.
			self assert:
				((result boundsOf: each) floatCenter distanceTo: radius asPoint) + ((result boundsOf: each) width / 2) <= (radius + 0.001) ] ]
]

{ #category : 'tests - top down' }
LmCirclePackLayoutTest >> testWithAnExtentLeafAreasFollowTheirWeights [

	| result |
	self addTwoWeightedPackages.
	result := graph computeLayout.
	self assert: (result boundsOf: (graph nodeFor: #b1 -> 4)) width / (result boundsOf: (graph nodeFor: #s1 -> 1)) width closeTo: 2
]

{ #category : 'tests - top down' }
LmCirclePackLayoutTest >> testWithAnExtentSiblingsKeepTheirGap [

	| result leaves |
	self addTwoWeightedPackages.
	result := graph computeLayout.
	leaves := graph nodes select: [ :each | each isLeaf and: [ each parent == (graph nodeFor: #big) ] ].
	leaves do: [ :a |
		leaves do: [ :b |
			a == b ifFalse: [
				self assert:
					((result boundsOf: a) floatCenter distanceTo: (result boundsOf: b) floatCenter) - ((result boundsOf: a) width / 2)
					- ((result boundsOf: b) width / 2) >= 3.9 ] ] ]
]

{ #category : 'tests - top down' }
LmCirclePackLayoutTest >> testWithAnExtentTheDrawingFillsIt [

	| result center padding |
	self addTwoWeightedPackages.
	result := graph computeLayout.
	padding := graph padding.
	center := (padding + 100) asPoint.
	self
		assert: (graph nodes
			 select: [ :each | each parent == graph ]
			 thenCollect: [ :each | ((result boundsOf: each) floatCenter distanceTo: center) + ((result boundsOf: each) width / 2) ]) max
		closeTo: 100
]

{ #category : 'tests - top down' }
LmCirclePackLayoutTest >> testWithoutAnExtentTheLayoutIsBottomUp [

	self deny: graph layout sizesNodes.
	graph layout extent: 100 @ 100.
	self assert: graph layout sizesNodes
]
