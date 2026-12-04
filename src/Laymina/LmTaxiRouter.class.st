"
I route edges with horizontal and vertical segments only, as an org chart (Cytoscape.js `taxi` edges): an edge leaves its source along the axis of the drawing, turns halfway to the next level, and reaches its target along the axis; an edge with waypoints (the long edges of `LmSugiyamaLayout`) turns that way between each two of them. I take my axis from `LmLinkRouter`, whose links I straighten. See `LmRouter` for loops and parallel edges.

```
   tree, top-down                     layered, a long edge through a waypoint
         [p]                                [a]
          |                                  |
    +-----+-----+   <- halfway               +----+
    |           |      between levels             |   <- waypoint of the
   [c]         [c]                           +----+      skipped layer
                                             |
                                            [b]
```

## Examples

```
LmTaxiRouter exampleOrgChart
```

## Design Rationale

- **A first step toward orthogonal routing (E17).** I do not avoid nodes: I rely on the layout putting nodes in levels, so that the space between two levels is free. A general orthogonal router, searching paths around nodes, is planned separately.
- **The axis of `LmLinkRouter`.** `#auto` takes the axis the edges mostly follow; a radial drawing has none, so I route it vertically (`axisFor:in:`).
- **Edges of the same parent share their trunk and their bar**, since they turn at the same height: the drawing reads as one fork per parent.
- Corners on a straight line and repeated points are dropped (`withoutStraightPoints:`), so a child right below its parent gets a straight edge and `LmLayoutMetrics` counts only real bends.

## Usage

1. Users give me to a graph (`LmGraph>>router:`) or choose `taxi` as the edge routing in the studio.
2. `LmLayoutEngine>>routeEdges` asks me for the points of the edges; my routes are polylines (`drawsCurves` answers false).

## Implementation Notes

- Like `LmLinkRouter`, I keep the axis of the graph being routed between `routeEdges:in:` and the routing of each edge.
"
Class {
	#name : 'LmTaxiRouter',
	#superclass : 'LmLinkRouter',
	#category : 'Laymina-Routing',
	#package : 'Laymina',
	#tag : 'Routing'
}

{ #category : 'examples' }
LmTaxiRouter class >> exampleOrgChart [
	"Inspect the routes of a small top-down tree: the edges of a parent go down, share a horizontal bar halfway to its children, and go down into them."

	<example>
	| graph result |
	graph := LmGraph new.
	graph layout: LmTreeLayout new.
	graph router: self instanceDefault.
	graph nodes: #( #a #b #c #d ) extent: [ :each | 30 @ 20 ].
	#( #( #a #b ) #( #a #c ) #( #a #d ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	result := graph computeLayout.
	^ (graph edges collect: [ :each | result routeOf: each ]) inspect
]

{ #category : 'private' }
LmTaxiRouter >> axisFor: aCollection in: aResult [
	"Answer the axis of my routes; a radial drawing has none, so I route it vertically."

	| found |
	found := super axisFor: aCollection in: aResult.
	^ found = #radial
		  ifTrue: [ #vertical ]
		  ifFalse: [ found ]
]

{ #category : 'testing' }
LmTaxiRouter >> drawsBezierCurves [

	^ false
]

{ #category : 'testing' }
LmTaxiRouter >> drawsCurves [

	^ false
]

{ #category : 'private' }
LmTaxiRouter >> elbowFrom: aPoint to: anotherPoint [
	"Answer the corners joining aPoint to anotherPoint with segments along my axis, across it, then along it again, turning halfway; none when they are already aligned."

	| middle |
	(aPoint x = anotherPoint x or: [ aPoint y = anotherPoint y ]) ifTrue: [ ^ #(  ) ].
	axis = #horizontal ifTrue: [
		middle := aPoint x + anotherPoint x / 2.
		^ {
			  (middle @ aPoint y).
			  (middle @ anotherPoint y) } ].
	middle := aPoint y + anotherPoint y / 2.
	^ {
		  (aPoint x @ middle).
		  (anotherPoint x @ middle) }
]

{ #category : 'private' }
LmTaxiRouter >> is: aPoint between: aStart and: anEnd [
	"Answer whether aPoint lies on the same horizontal or vertical line as aStart and anEnd, so that it is no corner of a route going from aStart to anEnd through it."

	^ (aStart x = aPoint x and: [ aPoint x = anEnd x ]) or: [ aStart y = aPoint y and: [ aPoint y = anEnd y ] ]
]

{ #category : 'private' }
LmTaxiRouter >> pointsOf: anEdge offset: aVector in: aResult [
	"Answer the orthogonal route of anEdge, moved sideways by aVector when other edges join the same nodes: it leaves its source along my axis, goes through the waypoints of the layout, turning halfway between two of them, and reaches its target along my axis."

	| source target hints start end anchors points |
	source := (aResult absoluteBoundsOf: anEdge source) floatCenter + aVector.
	target := (aResult absoluteBoundsOf: anEdge target) floatCenter + aVector.
	hints := (self waypointsOf: anEdge outsideItsContainersIn: aResult) collect: [ :each | each + aVector ].
	start := self
		         clip: (aResult absoluteBoundsOf: anEdge clippingSource)
		         from: source
		         toward: source + ((self directionFrom: source to: (hints ifEmpty: [ target ] ifNotEmpty: [ hints first ])) * self far).
	end := self
		       clip: (aResult absoluteBoundsOf: anEdge clippingTarget)
		       from: target
		       toward: target - ((self directionFrom: (hints ifEmpty: [ source ] ifNotEmpty: [ hints last ]) to: target) * self far).
	anchors := OrderedCollection new.
	anchors
		add: start;
		addAll: hints;
		add: end.
	points := OrderedCollection with: start.
	anchors overlappingPairsDo: [ :from :to |
		points
			addAll: (self elbowFrom: from to: to);
			add: to ].
	^ self withoutStraightPoints: points
]

{ #category : 'private' }
LmTaxiRouter >> withoutStraightPoints: aCollection [
	"Answer the points of aCollection without repeated points and without those in the middle of a straight line, which are no corners."

	| points |
	points := OrderedCollection new.
	aCollection do: [ :each |
		(points isNotEmpty and: [ points last = each ]) ifFalse: [
			(points size >= 2 and: [ self is: points last between: (points at: points size - 1) and: each ]) ifTrue: [ points removeLast ].
			points add: each ] ].
	^ points asArray
]
