"
I check routers: clipping to node bounds, straight routes, fanned parallel edges, growing loops, and polylines following waypoints.
"
Class {
	#name : 'LmRouterTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'tests - taxi' }
LmRouterTest >> assertOrthogonal: aCollection [

	aCollection overlappingPairsDo: [ :first :second | self assert: (first x = second x or: [ first y = second y ]) ]
]

{ #category : 'private' }
LmRouterTest >> clusterGraph [
	"Answer a graph with a node a beside a container x holding b and c, all 20 @ 20, x padded around its children."

	| graph x |
	graph := LmGraph new.
	graph addNode: #a extent: 20 @ 20.
	x := graph addNode: #x extent: 10 @ 10.
	graph addNode: #b extent: 20 @ 20 in: x.
	graph addNode: #c extent: 20 @ 20 in: x.
	^ graph
]

{ #category : 'private' }
LmRouterTest >> graphWithTwoNodes [

	| graph |
	graph := LmGraph new.
	graph layout: (LmHorizontalLineLayout new
		 gap: 20;
		 yourself).
	graph nodes: #( #a #b ) extent: [ :each | 10 @ 10 ].
	^ graph
]

{ #category : 'private' }
LmRouterTest >> is: aPoint onBorderOf: aRectangle [

	^ ((aRectangle expandBy: 0.01) containsPoint: aPoint) and: [ ((aRectangle insetBy: 0.01) containsPoint: aPoint) not ]
]

{ #category : 'tests - ortho' }
LmRouterTest >> lineGraphRoutedBy: aRouter [
	"Answer a graph with the nodes a, b and c in a row, 60 apart, and an edge from a to c."

	| graph |
	graph := LmGraph new.
	graph layout: (LmHorizontalLineLayout new
		 gap: 60;
		 yourself).
	graph router: aRouter.
	graph nodes: #( #a #b #c ) extent: [ :each | 30 @ 20 ].
	graph addEdgeFromModel: #a toModel: #c.
	^ graph
]

{ #category : 'tests - parallel' }
LmRouterTest >> stateMachineBundleWith: aRouter [
	"Answer the result of the state machine routed by aRouter and the routes, in absolute points, of its bundle of long edges between failed and connecting."

	| graph result |
	graph := LmSugiyamaLayout sampleStateMachine graph.
	graph router: aRouter.
	result := graph computeLayout.
	^ result -> ((graph edges select: [ :each |
		    (#( #failed #connecting ) includes: each source model) and: [ #( #failed #connecting ) includes: each target model ] ])
		   collect: [ :each | each -> (result absolutePointsOf: each) ])
]

{ #category : 'tests' }
LmRouterTest >> testClipFromAPointLeavesTheRectangleOnItsLine [

	| router rectangle |
	router := LmStraightRouter new.
	rectangle := 0 @ 0 corner: 10 @ 10.
	self assert: (router clip: rectangle from: 2 @ 5 toward: 22 @ 5) equals: 10 @ 5.
	self assert: (router clip: rectangle from: 2 @ 2 toward: 2 @ -8) equals: 2 @ 0.
	self assert: (router clip: rectangle from: 2 @ 2 toward: 4 @ 4) equals: 4 @ 4
]

{ #category : 'tests' }
LmRouterTest >> testClipKeepsAPointInsideTheRectangle [

	self assert: (LmStraightRouter new clip: (0 @ 0 extent: 20 @ 10) toward: 12 @ 6) equals: 12 @ 6
]

{ #category : 'tests' }
LmRouterTest >> testClipLeavesTheRectangleTowardThePoint [

	| router |
	router := LmStraightRouter new.
	self assert: (router clip: (0 @ 0 extent: 20 @ 10) toward: 110 @ 5) equals: 20 @ 5.
	self assert: (router clip: (0 @ 0 extent: 20 @ 10) toward: 10 @ 105) equals: 10 @ 10
]

{ #category : 'tests - loops' }
LmRouterTest >> testCornerLoopAvoidsTheSideWhereEdgesLeave [
	"b is on the right of a: the edge a -> b leaves the right side of a, so the loop of a goes around its top left corner."

	| graph loop result bounds points |
	graph := self graphWithTwoNodes.
	graph addEdgeFromModel: #a toModel: #b.
	loop := graph addEdgeFromModel: #a toModel: #a.
	result := graph computeLayout.
	bounds := result absoluteBoundsOf: loop source.
	points := result absolutePointsOf: loop.
	self assert: points first y equals: bounds top.
	self assert: points last x equals: bounds left
]

{ #category : 'tests - loops' }
LmRouterTest >> testCornerLoopEndsStayOnTheirNode [

	| graph loop result bounds points |
	graph := self graphWithTwoNodes.
	graph router loopSize: 200.
	loop := graph addEdgeFromModel: #a toModel: #a.
	result := graph computeLayout.
	bounds := result absoluteBoundsOf: loop source.
	points := result absolutePointsOf: loop.
	self assert: (points first x between: bounds left and: bounds right).
	self assert: (points last y between: bounds top and: bounds bottom)
]

{ #category : 'tests - loops' }
LmRouterTest >> testCornerLoopLeavesTheTopAndReachesTheRightSide [

	| graph loop result bounds points |
	graph := self graphWithTwoNodes.
	loop := graph addEdgeFromModel: #a toModel: #a.
	result := graph computeLayout.
	bounds := result absoluteBoundsOf: loop source.
	points := result absolutePointsOf: loop.
	self assert: points first y equals: bounds top.
	self assert: points last x equals: bounds right
]

{ #category : 'tests - loops' }
LmRouterTest >> testCornerLoopsGrowWithTheirRank [

	| graph first second result |
	graph := self graphWithTwoNodes.
	first := graph addEdgeFromModel: #a toModel: #a.
	second := graph addEdgeFromModel: #a toModel: #a.
	result := graph computeLayout.
	self assert: (result routeOf: second) bounds width > (result routeOf: first) bounds width
]

{ #category : 'tests - loops' }
LmRouterTest >> testCornerLoopsOfANodeShareTheirCorner [

	| graph first second result bounds |
	graph := self graphWithTwoNodes.
	graph addEdgeFromModel: #a toModel: #b.
	first := graph addEdgeFromModel: #a toModel: #a.
	second := graph addEdgeFromModel: #a toModel: #a.
	result := graph computeLayout.
	bounds := result absoluteBoundsOf: first source.
	self assert: (result absolutePointsOf: first) last x equals: bounds left.
	self assert: (result absolutePointsOf: second) last x equals: bounds left
]

{ #category : 'tests - compound edges' }
LmRouterTest >> testEdgeIntoAContainerStopsAtItsNodeByDefault [

	| graph result points |
	graph := self clusterGraph.
	graph addEdgeFromModel: #a toModel: #b.
	result := graph computeLayout.
	points := result absolutePointsOf: graph edges first.
	self assert: (self is: points last onBorderOf: (result absoluteBoundsOf: (graph nodeFor: #b)))
]

{ #category : 'tests - compound edges' }
LmRouterTest >> testHeadContainerHoldingBothEndsIsIgnored [
	"As in dot: an edge inside the container is not clipped at its border."

	| graph edge result |
	graph := self clusterGraph.
	edge := graph addEdgeFromModel: #b toModel: #c.
	edge headContainer: (graph nodeFor: #x).
	result := graph computeLayout.
	self assert: (self is: (result absolutePointsOf: edge) last onBorderOf: (result absoluteBoundsOf: (graph nodeFor: #c)))
]

{ #category : 'tests - compound edges' }
LmRouterTest >> testHeadContainerStopsTheEdgeAtTheContainerBorder [

	| graph edge result points |
	graph := self clusterGraph.
	edge := graph addEdgeFromModel: #a toModel: #b.
	edge headContainer: (graph nodeFor: #x).
	result := graph computeLayout.
	points := result absolutePointsOf: edge.
	self assert: (self is: points last onBorderOf: (result absoluteBoundsOf: (graph nodeFor: #x))).
	self assert: (self is: points first onBorderOf: (result absoluteBoundsOf: (graph nodeFor: #a)))
]

{ #category : 'tests - compound edges' }
LmRouterTest >> testHeadContainerWithTheStraightAndPolylineRouters [

	{
		LmStraightRouter new.
		LmPolylineRouter new } do: [ :router |
			| graph edge result |
			graph := self clusterGraph.
			graph router: router.
			edge := graph addEdgeFromModel: #a toModel: #b.
			edge headContainer: (graph nodeFor: #x).
			result := graph computeLayout.
			self assert: (self is: (result absolutePointsOf: edge) last onBorderOf: (result absoluteBoundsOf: (graph nodeFor: #x))) ]
]

{ #category : 'tests - link' }
LmRouterTest >> testLinkRouteFollowsALeftToRightTree [

	| graph result points sourceBounds targetBounds |
	graph := self treeGraphOrientedBy: #leftRight.
	result := graph computeLayout.
	points := result absolutePointsOf: graph edges last.
	sourceBounds := result absoluteBoundsOf: (graph nodeFor: #a).
	targetBounds := result absoluteBoundsOf: (graph nodeFor: #c).
	self assert: points first equals: sourceBounds right @ sourceBounds center y.
	self assert: points last equals: targetBounds left @ targetBounds center y.
	self assert: points second y equals: points first y.
	self assert: points third y equals: points last y
]

{ #category : 'tests - link' }
LmRouterTest >> testLinkRouteIsAnSCurveFromParentToChild [

	| graph result route sourceBounds targetBounds middle |
	graph := self treeGraphOrientedBy: #topDown.
	result := graph computeLayout.
	route := result routeOf: graph edges last.
	sourceBounds := result absoluteBoundsOf: (graph nodeFor: #a).
	targetBounds := result absoluteBoundsOf: (graph nodeFor: #c).
	middle := sourceBounds bottom + targetBounds top / 2.
	self assert: route isCurved.
	self assert: route isBezier.
	self assert: (result absolutePointsOf: graph edges last) equals: {
		(sourceBounds center x @ sourceBounds bottom).
		(sourceBounds center x @ middle).
		(targetBounds center x @ middle).
		(targetBounds center x @ targetBounds top) }
]

{ #category : 'tests - link' }
LmRouterTest >> testLinkRouteOfALoopIsRound [

	| graph edge route |
	graph := self treeGraphOrientedBy: #topDown.
	edge := graph addEdgeFromModel: #b toModel: #b.
	route := graph computeLayout routeOf: edge.
	self assert: route points size equals: 4.
	self assert: route curves size equals: 1
]

{ #category : 'tests - link' }
LmRouterTest >> testLinkRouteOfARadialTreeLeavesItsNodesAlongTheRadius [

	| graph result center |
	graph := self treeGraphOrientedBy: #topDown.
	#( #d #e #f ) do: [ :each |
		graph addNode: each extent: 20 @ 10.
		graph addEdgeFromModel: #b toModel: each ].
	graph layout: LmRadialTreeLayout new.
	graph router orientation: #radial.
	result := graph computeLayout.
	center := (result absoluteBoundsOf: (graph nodeFor: #a)) floatCenter.
	graph edges reject: [ :each | each source model = #a ] thenDo: [ :each |
		| points |
		points := result absolutePointsOf: each.
		self assert: (points second - points first crossProduct: points first - center) abs < 0.001.
		self assert: (points third - points last crossProduct: points last - center) abs < 0.001 ]
]

{ #category : 'tests - link' }
LmRouterTest >> testLinkRouterIsRadialForARadialTree [

	| graph |
	graph := self treeGraphOrientedBy: #topDown.
	graph layout: LmRadialTreeLayout new.
	self assert: (graph router axisOf: graph edges in: graph computeLayout) equals: #radial
]

{ #category : 'tests - link' }
LmRouterTest >> testLinkRoutesOfParallelEdgesAreApart [

	| graph first second result |
	graph := self treeGraphOrientedBy: #topDown.
	first := graph edges first.
	second := graph addEdgeFromModel: #a toModel: #b.
	result := graph computeLayout.
	self assert: (result routeOf: second) points size equals: 4.
	self deny: (result routeOf: first) points first equals: (result routeOf: second) points first
]

{ #category : 'tests - loops' }
LmRouterTest >> testLoopStyleIsKeptWhenTheRoutingChanges [

	| router |
	router := LmPolylineRouter new.
	router copySettingsFrom: (LmRouter new
		 loopStyle: #side;
		 yourself).
	self assert: router loopStyle equals: #side
]

{ #category : 'tests' }
LmRouterTest >> testOddMiddleParallelEdgeStaysStraight [

	| graph edges result |
	graph := self graphWithTwoNodes.
	edges := (1 to: 3) collect: [ :each | graph addEdgeFromModel: #a toModel: #b ].
	result := graph computeLayout.
	self assert: (result routeOf: edges second) points size equals: 2
]

{ #category : 'tests - spline' }
LmRouterTest >> testOnlyTheSplineRouterDrawsCurves [

	self deny: LmStraightRouter new drawsCurves.
	self deny: LmPolylineRouter new drawsCurves.
	self assert: LmSplineRouter new drawsCurves
]

{ #category : 'tests - ortho' }
LmRouterTest >> testOrthoNudgedRoutesSharingACorridorDoNotCross [

	| graph result inner outer |
	graph := self lineGraphRoutedBy: LmOrthoRouter new.
	graph addEdgeFromModel: #a toModel: #c.
	result := graph computeLayout.
	inner := result absolutePointsOf: graph edges first.
	outer := result absolutePointsOf: graph edges last.
	inner third y > outer third y ifTrue: [
		| swap |
		swap := inner.
		inner := outer.
		outer := swap ].
	self assertOrthogonal: inner.
	self assertOrthogonal: outer.
	self assert: outer second x < inner second x.
	self assert: outer third x > inner third x
]

{ #category : 'tests - ortho' }
LmRouterTest >> testOrthoNudgingKeepsSegmentsWithinTheMargin [

	| graph result b |
	graph := self lineGraphRoutedBy: LmOrthoRouter new.
	3 timesRepeat: [ graph addEdgeFromModel: #a toModel: #c ].
	result := graph computeLayout.
	b := result absoluteBoundsOf: (graph nodeFor: #b).
	graph edges do: [ :each |
		self assert: ((result absolutePointsOf: each) allButFirst allButLast allSatisfy: [ :point | point y > b bottom ]) ]
]

{ #category : 'tests - ortho' }
LmRouterTest >> testOrthoParallelEdgesGetTheirOwnTracks [

	| graph result first second |
	graph := self lineGraphRoutedBy: LmOrthoRouter new.
	graph addEdgeFromModel: #a toModel: #b.
	graph addEdgeFromModel: #a toModel: #b.
	result := graph computeLayout.
	first := result absolutePointsOf: (graph edges at: 2).
	second := result absolutePointsOf: (graph edges at: 3).
	self assert: first size equals: 2.
	self assert: second size equals: 2.
	self assert: (second first y - first first y) abs equals: 10
]

{ #category : 'tests - ortho' }
LmRouterTest >> testOrthoRouteBetweenFreeNodesIsStraight [

	| graph result points |
	graph := self lineGraphRoutedBy: LmOrthoRouter new.
	graph addEdgeFromModel: #a toModel: #b.
	result := graph computeLayout.
	points := result absolutePointsOf: graph edges last.
	self assert: points equals: {
		(30 @ 10).
		(90 @ 10) }
]

{ #category : 'tests - ortho' }
LmRouterTest >> testOrthoRouteEntersItsTargetThroughASide [

	| graph result points c |
	graph := self lineGraphRoutedBy: LmOrthoRouter new.
	result := graph computeLayout.
	points := result absolutePointsOf: graph edges first.
	c := result absoluteBoundsOf: (graph nodeFor: #c).
	self assert: points last equals: c bottomCenter.
	self assert: (points at: points size - 1) x equals: points last x
]

{ #category : 'tests - ortho' }
LmRouterTest >> testOrthoRouteGoesAroundANode [

	| graph result points b |
	graph := self lineGraphRoutedBy: LmOrthoRouter new.
	result := graph computeLayout.
	points := result absolutePointsOf: graph edges first.
	b := result absoluteBoundsOf: (graph nodeFor: #b).
	self assertOrthogonal: points.
	self assert: points size equals: 4.
	points overlappingPairsDo: [ :first :second |
		self deny: ((b insetBy: 1) intersects: (Rectangle encompassing: {
			  first.
			  second })) ]
]

{ #category : 'tests - ortho' }
LmRouterTest >> testOrthoRouteKeepsItsMarginFromNodes [

	| graph result points b |
	graph := self lineGraphRoutedBy: (LmOrthoRouter new
		          margin: 25;
		          yourself).
	result := graph computeLayout.
	points := result absolutePointsOf: graph edges first.
	b := result absoluteBoundsOf: (graph nodeFor: #b).
	self assert: (points detectMax: [ :each | each y ]) y equals: b bottom + 25
]

{ #category : 'tests' }
LmRouterTest >> testParallelEdgesAreFannedApart [

	| graph first second result |
	graph := self graphWithTwoNodes.
	first := graph addEdgeFromModel: #a toModel: #b.
	second := graph addEdgeFromModel: #b toModel: #a.
	result := graph computeLayout.
	self assert: (result routeOf: first) points size equals: 3.
	self
		assert: ((result routeOf: first) points second y - (result routeOf: second) points second y) abs
		equals: LmRouter new parallelSpacing
]

{ #category : 'tests' }
LmRouterTest >> testParallelEdgesShareTheirEnds [

	| graph first second result |
	graph := self graphWithTwoNodes.
	graph router parallelEnds: #shared.
	first := graph addEdgeFromModel: #a toModel: #b.
	second := graph addEdgeFromModel: #a toModel: #b.
	result := graph computeLayout.
	self assert: (result routeOf: first) points first equals: (result routeOf: second) points first.
	self assert: (result routeOf: first) points last equals: (result routeOf: second) points last.
	self
		assert: ((result routeOf: first) points second y - (result routeOf: second) points second y) abs
		equals: LmRouter new parallelSpacing
]

{ #category : 'tests' }
LmRouterTest >> testParallelEdgesSpreadTheirEnds [

	| graph first second result firstPoints secondPoints |
	graph := self graphWithTwoNodes.
	graph nodes do: [ :each | each extent: 40 @ 40 ].
	graph router parallelEnds: #spread.
	first := graph addEdgeFromModel: #a toModel: #b.
	second := graph addEdgeFromModel: #a toModel: #b.
	result := graph computeLayout.
	firstPoints := (result routeOf: first) points.
	secondPoints := (result routeOf: second) points.
	self assert: firstPoints size equals: 2.
	self assert: firstPoints first y equals: firstPoints last y.
	self assert: (firstPoints first y - secondPoints first y) abs equals: LmRouter new parallelSpacing
]

{ #category : 'tests' }
LmRouterTest >> testParallelEdgesSpreadWithinASmallNode [

	| graph edges result starts bounds |
	graph := self graphWithTwoNodes.
	graph router parallelEnds: #spread.
	edges := (1 to: 3) collect: [ :each | graph addEdgeFromModel: #a toModel: #b ].
	result := graph computeLayout.
	starts := edges collect: [ :each | (result routeOf: each) points first ].
	bounds := (result absoluteBoundsOf: (graph nodeFor: #a)) expandBy: 0.5.
	self assert: (starts allSatisfy: [ :each | bounds containsPoint: each ]).
	self assert: (starts collect: [ :each | each y ] as: Set) size equals: 3
]

{ #category : 'tests - parallel' }
LmRouterTest >> testParallelLongEdgesDoNotCrossEachOther [

	{
		LmPolylineRouter new.
		LmSplineRouter new } do: [ :router |
			| bundle routes |
			bundle := self stateMachineBundleWith: router.
			routes := bundle value collect: [ :each | (bundle key routeOf: each key) drawnPoints ].
			self assert: (LmLayoutMetrics new crossingsOf: routes) equals: 0 ]
]

{ #category : 'tests - parallel' }
LmRouterTest >> testParallelLongEdgesKeepTheirBends [
	"Every edge of the bundle goes through as many bends as the layout gave it, moved sideways: none is cut short through a middle point."

	| bundle |
	bundle := self stateMachineBundleWith: LmPolylineRouter new.
	self assert: bundle value size equals: 3.
	bundle value do: [ :each | self assert: each value size equals: (bundle key absoluteWaypointsOf: each key) size + 2 ]
]

{ #category : 'tests' }
LmRouterTest >> testPolylineFollowsTheWaypointsOfTheLayout [
	"The ends are clipped toward the waypoint, on the bottom side of each node."

	| graph edge result points |
	graph := self graphWithTwoNodes.
	edge := graph addEdgeFromModel: #a toModel: #b.
	result := LmLayoutResult on: graph.
	result setBounds: (0 @ 0 extent: 10 @ 10) of: (graph nodeFor: #a).
	result setBounds: (30 @ 0 extent: 10 @ 10) of: (graph nodeFor: #b).
	result setWaypoints: { (20 @ 50) } of: edge.
	points := (LmPolylineRouter new routeEdges: { edge } in: result) at: edge.
	self assert: points size equals: 3.
	{
		(20 / 3 @ 10).
		(20 @ 50).
		(100 / 3 @ 10) } with: points do: [ :expected :actual | self assert: (expected distanceTo: actual) < 0.0001 ]
]

{ #category : 'tests' }
LmRouterTest >> testPolylineWithoutWaypointsIsStraight [

	| graph edge result |
	graph := self graphWithTwoNodes.
	graph router: LmPolylineRouter new.
	edge := graph addEdgeFromModel: #a toModel: #b.
	result := graph computeLayout.
	self assert: (result routeOf: edge) points asArray equals: {
		(10 @ 5).
		(30 @ 5) }
]

{ #category : 'tests - spline' }
LmRouterTest >> testRoutesOfASplineRouterAreCurved [

	| graph result |
	graph := LmGraph new.
	#( #a #b #c ) do: [ :each | graph addNode: each extent: 20 @ 10 ].
	#( #( #a #b ) #( #b #c ) #( #a #c ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	graph layout: LmSugiyamaLayout new.
	graph router: LmSplineRouter new.
	result := graph computeLayout.
	graph edges do: [ :each | self assert: (result routeOf: each) isCurved ].
	self assert: (result routeOf: graph edges last) drawnPoints size > (result routeOf: graph edges last) points size
]

{ #category : 'tests - loops' }
LmRouterTest >> testSideLoopsGoAroundTheRightSideAndGrow [

	| graph first second result |
	graph := self graphWithTwoNodes.
	graph router loopStyle: #side.
	first := graph addEdgeFromModel: #a toModel: #a.
	second := graph addEdgeFromModel: #a toModel: #a.
	result := graph computeLayout.
	self assert: (result routeOf: first) points first x equals: 10.
	self assert: (result routeOf: second) bounds width equals: 2 * (result routeOf: first) bounds width
]

{ #category : 'tests - spline' }
LmRouterTest >> testSplineCurvesLeaveTheirPointsAcrossTheLayers [
	"Each curve leaves and reaches its ends across the layers: its handles are vertical, or, for an edge moved aside in a bundle, both leaned sideways by the same amount (the curve moved as a whole)."

	| graph result |
	graph := LmSugiyamaLayout samplePackages graph.
	graph router: LmSplineRouter new.
	result := graph computeLayout.
	graph edges do: [ :each |
		(result routeOf: each) curves do: [ :curve |
			self assert: (curve second x - curve first x closeTo: curve third x - curve fourth x) ] ]
]

{ #category : 'tests - spline' }
LmRouterTest >> testSplineCurvesStayInTheBoxOfTheirPolylineSegments [

	| graph result |
	graph := LmSugiyamaLayout samplePackages graph.
	graph router: LmSplineRouter new.
	result := graph computeLayout.
	graph edges do: [ :each |
		| route |
		route := result routeOf: each.
		route curves do: [ :curve |
			| box |
			box := (curve first corner: curve last) expandBy: 0.001.
			1 to: 10 do: [ :step | self assert: (box containsPoint: (route pointOf: curve at: step / 10)) ] ] ]
]

{ #category : 'tests - spline' }
LmRouterTest >> testSplineParallelEdgesAreDrawn [
	"Two edges between the same states, one each way: each route is a whole number of cubic curves, so it is drawn."

	| graph result |
	graph := LmSugiyamaLayout sampleStateMachine graph.
	graph router: LmSplineRouter new.
	result := graph computeLayout.
	graph edges do: [ :each |
		| route |
		route := result routeOf: each.
		route points size > 2 ifTrue: [
			self assert: route points size - 1 \\ 3 equals: 0.
			self assert: route curves isNotEmpty ] ]
]

{ #category : 'tests - spline' }
LmRouterTest >> testSplineRoutesAreOneCurvePerPolylineSegment [
	"Each spline route is the polyline route of its edge made smooth once: one cubic curve per segment, for edges alone and in bundles; an edge moved aside in a bundle across one layer gap stays one curve."

	| graph polylines result |
	graph := LmSugiyamaLayout sampleStateMachine graph.
	graph router: LmPolylineRouter new.
	result := graph computeLayout.
	polylines := graph edges reject: [ :each | each isLoop ] thenCollect: [ :each | each -> (result routeOf: each) points size ].
	graph router: LmSplineRouter new.
	result := graph computeLayout.
	polylines do: [ :each |
		| size |
		size := (result routeOf: each key) points size.
		each value > 2 ifTrue: [ self assert: (size = (each value - 1 * 3 + 1) or: [ size = 4 ]) ] ]
]

{ #category : 'tests - spline' }
LmRouterTest >> testSplineRoutesOfLayeredLayoutsCrossNoMoreThanPolylines [
	"Curves of a layered layout cross where their polylines do (J7): S-curves across the same layer gap only cross where their straight segments do, so single segments are curved too and edges moved aside in a bundle stay one curve."

	| crossings |
	crossings := {
		             LmPolylineRouter.
		             LmSplineRouter } collect: [ :each |
			             | graph |
			             graph := LmSugiyamaLayout sampleWideTree graph.
			             graph router: each new.
			             graph computeLayout metrics crossings ].
	self assert: crossings last equals: crossings first
]

{ #category : 'tests' }
LmRouterTest >> testStraightRouteJoinsTheBordersOfBothNodes [

	| graph edge result |
	graph := self graphWithTwoNodes.
	edge := graph addEdgeFromModel: #a toModel: #b.
	result := graph computeLayout.
	self assert: (result routeOf: edge) points asArray equals: {
		(10 @ 5).
		(30 @ 5) }
]

{ #category : 'tests - compound edges' }
LmRouterTest >> testTailContainerStartsTheEdgeAtTheContainerBorder [

	| graph edge result points |
	graph := self clusterGraph.
	edge := graph addEdgeFromModel: #b toModel: #a.
	edge tailContainer: (graph nodeFor: #x).
	result := graph computeLayout.
	points := result absolutePointsOf: edge.
	self assert: (self is: points first onBorderOf: (result absoluteBoundsOf: (graph nodeFor: #x))).
	self assert: (self is: points last onBorderOf: (result absoluteBoundsOf: (graph nodeFor: #a)))
]

{ #category : 'tests - taxi' }
LmRouterTest >> testTaxiRouteFollowsALeftToRightTree [

	| graph points |
	graph := self treeGraphOrientedBy: #leftRight.
	graph router: LmTaxiRouter new.
	points := graph computeLayout absolutePointsOf: graph edges last.
	self assert: points size equals: 4.
	self assert: points first y equals: points second y.
	self assert: points second x equals: points third x.
	self assert: points third y equals: points last y
]

{ #category : 'tests - taxi' }
LmRouterTest >> testTaxiRouteOfAChildRightBelowIsStraight [

	| graph result |
	graph := LmGraph new.
	graph nodes: #( #a #b ) extent: [ :each | 20 @ 10 ].
	graph addEdgeFromModel: #a toModel: #b.
	graph layout: LmTreeLayout new.
	graph router: LmTaxiRouter new.
	result := graph computeLayout.
	self assert: (result absolutePointsOf: graph edges first) size equals: 2
]

{ #category : 'tests - taxi' }
LmRouterTest >> testTaxiRouteTurnsHalfwayBetweenLevels [

	| graph result sourceBounds targetBounds middle |
	graph := self treeGraphOrientedBy: #topDown.
	graph router: LmTaxiRouter new.
	result := graph computeLayout.
	sourceBounds := result absoluteBoundsOf: (graph nodeFor: #a).
	targetBounds := result absoluteBoundsOf: (graph nodeFor: #c).
	middle := sourceBounds bottom + targetBounds top / 2.
	self deny: (result routeOf: graph edges last) isCurved.
	self assert: (result absolutePointsOf: graph edges last) equals: {
		(sourceBounds center x @ sourceBounds bottom).
		(sourceBounds center x @ middle).
		(targetBounds center x @ middle).
		(targetBounds center x @ targetBounds top) }
]

{ #category : 'tests - taxi' }
LmRouterTest >> testTaxiRouterIsVerticalForARadialTree [

	| graph |
	graph := self treeGraphOrientedBy: #topDown.
	graph layout: LmRadialTreeLayout new.
	graph router: LmTaxiRouter new.
	self assert: (graph router axisFor: graph edges in: graph computeLayout) equals: #vertical
]

{ #category : 'tests - taxi' }
LmRouterTest >> testTaxiRoutesOfALayeredLayoutAreOrthogonal [

	| graph result |
	graph := LmGraph new.
	graph nodes: #( #a #b #c #d ) extent: [ :each | 20 @ 10 ].
	#( #( #a #b ) #( #b #c ) #( #c #d ) #( #a #d ) #( #a #c ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	graph layout: LmSugiyamaLayout new.
	graph router: LmTaxiRouter new.
	result := graph computeLayout.
	graph edges do: [ :each | self assertOrthogonal: (result absolutePointsOf: each) ].
	self assert: (result absolutePointsOf: graph edges fourth) size > 4
]

{ #category : 'tests - taxi' }
LmRouterTest >> testTaxiRoutesOfParallelEdgesAndLoopsAreOrthogonal [

	| graph result |
	graph := self treeGraphOrientedBy: #topDown.
	graph router: LmTaxiRouter new.
	graph addEdgeFromModel: #a toModel: #b.
	graph addEdgeFromModel: #b toModel: #b.
	result := graph computeLayout.
	graph edges do: [ :each | self assertOrthogonal: (result absolutePointsOf: each) ]
]

{ #category : 'tests - link' }
LmRouterTest >> treeGraphOrientedBy: aSymbol [

	| graph |
	graph := LmGraph new.
	graph nodes: #( #a #b #c ) extent: [ :each | 20 @ 10 ].
	graph
		addEdgeFromModel: #a toModel: #b;
		addEdgeFromModel: #a toModel: #c.
	graph layout: (LmTreeLayout new
		 orientation: aSymbol;
		 yourself).
	graph router: LmLinkRouter new.
	^ graph
]
