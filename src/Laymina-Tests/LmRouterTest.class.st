"
I check routers: clipping to node bounds, straight routes, fanned parallel edges, growing loops, and polylines following waypoints.
"
Class {
	#name : 'LmRouterTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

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

{ #category : 'tests' }
LmRouterTest >> testLoopsGoAroundTheRightSideAndGrow [

	| graph first second result |
	graph := self graphWithTwoNodes.
	first := graph addEdgeFromModel: #a toModel: #a.
	second := graph addEdgeFromModel: #a toModel: #a.
	result := graph computeLayout.
	self assert: (result routeOf: first) points first x equals: 10.
	self assert: (result routeOf: second) bounds width equals: 2 * (result routeOf: first) bounds width
]

{ #category : 'tests' }
LmRouterTest >> testOddMiddleParallelEdgeStaysStraight [

	| graph edges result |
	graph := self graphWithTwoNodes.
	edges := (1 to: 3) collect: [ :each | graph addEdgeFromModel: #a toModel: #b ].
	result := graph computeLayout.
	self assert: (result routeOf: edges second) points size equals: 2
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
