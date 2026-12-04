"
I route edges with horizontal and vertical segments only, around the nodes in their way, in any layout (dot's `splines=ortho`). Each edge leaves its source through the middle of a side, runs at least `margin` away from the other nodes, and enters its target through the middle of a side. Among all the ways, I take the cheapest: its length plus `bendCost` for each bend. `LmOrthoSearch` finds that way for one edge. See `LmRouter` for loops.

```
   [a]       [b]       [c]          a -> c, b in the way
    |                   ^
    |  margin           |
    +-------------------+          runs under b, margin below it
```

## Examples

```
LmOrthoRouter exampleAroundANode
```

## Design Rationale

- **Any layout, not only layered ones.** `LmTaxiRouter` relies on the layout leaving the space between levels free; I search a way around the nodes, so force, grid or circle drawings get orthogonal edges too.
- **I choose the sides myself.** There is no port model yet (E15): the search starts from the four sides of the source and ends on the four sides of the target, and the cheapest pair wins.
- **The bend cost trades length for bends.** Without it, the shortest route often zigzags; with it, a route with fewer bends wins unless it is much longer.
- **Containers are not obstacles.** Only the nodes holding no other node are padded and avoided; an edge may cross the border of a container.
- **Route first, then nudge.** Each edge is searched alone, so parallel edges and edges using the same corridor first lie on one line. `nudge:` then gives each its own track, `parallelSpacing` apart (closer when more than `2 * margin / parallelSpacing` share a line, so that they stay clear of the nodes). A route going on toward one side gets the track on that side, and the longer of two routes turning the same way goes outside, so nested routes do not cross:

```
   before            after
   [a]     [c]       [a]     [c]
    |       |         ||     ||
    +=======+         |+-----+|
                      +-------+
```
- When no way exists (an end enclosed by other nodes), the edge is a straight line between the borders of its ends.

## Usage

1. Users give me to a graph (`LmGraph>>router:`) or choose `ortho` as the edge routing in the studio.
2. `LmLayoutEngine>>routeEdges` asks me for the points of the edges (`routeEdges:in:`); my routes are polylines.

## Implementation Notes

- `routeEdges:in:` pads the bounds of the nodes once and keeps them in `boxes` while the edges are routed; each edge then runs one `LmOrthoSearch` over the boxes outside its ends. Nudging moves whole segments (`LmRouteSegment>>moveTo:across:`): first the horizontal ones, then the vertical ones, so the routes stay orthogonal.
- The search answers every grid point it passes; I drop the straight ones (`withoutStraightPoints:`), so `LmLayoutMetrics` counts only real bends.
"
Class {
	#name : 'LmOrthoRouter',
	#superclass : 'LmRouter',
	#instVars : [
		'margin',
		'bendCost',
		'boxes'
	],
	#category : 'Laymina-Routing',
	#package : 'Laymina',
	#tag : 'Routing'
}

{ #category : 'examples' }
LmOrthoRouter class >> exampleAroundANode [
	"Inspect the route from a to c, three nodes in a row: it leaves a through its bottom, runs under b, and enters c through its bottom."

	<example>
	| graph result |
	graph := LmGraph new.
	graph layout: (LmHorizontalLineLayout new
		 gap: 60;
		 yourself).
	graph router: self instanceDefault.
	graph nodes: #( #a #b #c ) extent: [ :each | 30 @ 20 ].
	graph addEdgeFromModel: #a toModel: #c.
	result := graph computeLayout.
	^ (result absolutePointsOf: graph edges first) inspect
]

{ #category : 'accessing' }
LmOrthoRouter >> bendCost [

	^ bendCost
]

{ #category : 'accessing' }
LmOrthoRouter >> bendCost: aNumber [
	"Set the length a route is ready to add to save one bend."

	bendCost := aNumber
]

{ #category : 'nudging' }
LmOrthoRouter >> groupsOf: aCollectionOfSegments across: aSelector [
	"Answer the groups of segments on the same line whose ranges overlap, directly or through other segments of the group."

	| along lines groups |
	along := self otherCoordinate: aSelector.
	lines := aCollectionOfSegments groupedBy: [ :each | each coordinate: aSelector ].
	groups := OrderedCollection new.
	lines do: [ :line |
		| sorted group reach |
		sorted := line sorted: [ :a :b | (a low: along) <= (b low: along) ].
		group := OrderedCollection new.
		groups add: group.
		reach := sorted first low: along.
		sorted do: [ :each |
			((each low: along) >= reach and: [ group isNotEmpty ]) ifTrue: [ groups add: (group := OrderedCollection new) ].
			group add: each.
			reach := reach max: (each high: along) ] ].
	^ groups select: [ :each | each size > 1 ]
]

{ #category : 'initialization' }
LmOrthoRouter >> initialize [

	super initialize.
	margin := 10.
	bendCost := 30
]

{ #category : 'accessing' }
LmOrthoRouter >> margin [

	^ margin
]

{ #category : 'accessing' }
LmOrthoRouter >> margin: aNumber [
	"Set how far routes keep from the nodes they go around, and how far they run straight out of a node before turning."

	margin := aNumber
]

{ #category : 'nudging' }
LmOrthoRouter >> nudge: aCollectionOfRoutes [
	"Give each segment sharing a line with others its own track: first the horizontal segments, then the vertical ones. A track moves a whole segment, so the routes stay orthogonal."

	self nudge: aCollectionOfRoutes across: #y.
	self nudge: aCollectionOfRoutes across: #x
]

{ #category : 'nudging' }
LmOrthoRouter >> nudge: aCollectionOfRoutes across: aSelector [
	"Spread the segments whose points have the same aSelector coordinate (#y for horizontal segments) and whose ranges overlap."

	| along segments |
	along := self otherCoordinate: aSelector.
	segments := OrderedCollection new.
	aCollectionOfRoutes do: [ :route |
		1 to: route size - 1 do: [ :index |
			| segment |
			segment := LmRouteSegment route: route index: index.
			(segment low: aSelector) = (segment high: aSelector) & ((segment low: along) < (segment high: along)) ifTrue: [
				segments add: segment ] ] ].
	(self groupsOf: segments across: aSelector) do: [ :each | self spread: each across: aSelector ]
]

{ #category : 'private' }
LmOrthoRouter >> obstaclesFor: anEdge around: anArrayOfRectangles [
	"Answer the padded boxes anEdge goes around: those of the nodes outside its ends, and its two ends themselves, so that it leaves and enters them only through a side."

	| ends |
	ends := {
		        anEdge clippingSource.
		        anEdge clippingTarget }.
	^ ((boxes keys reject: [ :node | ends anySatisfy: [ :end | node == end or: [ node isInside: end ] ] ])
		   collect: [ :each | boxes at: each ]
		   as: OrderedCollection) , (anArrayOfRectangles collect: [ :each | each expandBy: margin ])
]

{ #category : 'nudging' }
LmOrthoRouter >> otherCoordinate: aSelector [

	^ aSelector = #y
		  ifTrue: [ #x ]
		  ifFalse: [ #y ]
]

{ #category : 'routing' }
LmOrthoRouter >> pointsOf: anEdge in: aResult [
	"Answer the cheapest orthogonal route around the other nodes, or a straight line when they leave no way."

	| source target path |
	source := aResult absoluteBoundsOf: anEdge clippingSource.
	target := aResult absoluteBoundsOf: anEdge clippingTarget.
	path := LmOrthoSearch new
		        margin: margin;
		        bendCost: bendCost;
		        obstacles: (self obstaclesFor: anEdge around: {
			         source.
			         target });
		        pathFrom: source to: target.
	path ifNil: [
		^ {
			  (self clip: source toward: target floatCenter).
			  (self clip: target toward: source floatCenter) } ].
	^ self withoutStraightPoints: path
]

{ #category : 'private' }
LmOrthoRouter >> pointsOf: anEdge offset: aVector in: aResult [
	"Parallel edges first take the same route; nudging (routeEdges:in:) then gives each its own track."

	^ self pointsOf: anEdge in: aResult
]

{ #category : 'routing' }
LmOrthoRouter >> routeEdges: aCollection in: aResult [
	"Pad the bounds of every node that holds no other node, route each edge around these boxes, then nudge apart the segments that share a line."

	| containers points |
	containers := (aResult graph nodes collect: [ :each | each parent ]) asIdentitySet.
	boxes := IdentityDictionary new.
	aResult graph nodes do: [ :each |
		(containers includes: each) ifFalse: [ boxes at: each put: ((aResult absoluteBoundsOf: each) expandBy: margin) ] ].
	points := super routeEdges: aCollection in: aResult.
	self nudge: (aCollection reject: [ :each | each isLoop ] thenCollect: [ :each | points at: each ]).
	^ points
]

{ #category : 'nudging' }
LmOrthoRouter >> spread: aGroup across: aSelector [
	"Put the segments of aGroup on tracks parallelSpacing apart, centered on their line, at most margin away from it so that they stay clear of the nodes. A segment whose route goes on toward smaller coordinates takes a track on that side; among segments turning the same way, the longer one goes outside, so that nested routes do not cross."

	| line spacing sorted |
	line := aGroup first coordinate: aSelector.
	spacing := parallelSpacing min: margin * 2 / aGroup size.
	sorted := aGroup asArray sort: [ :a :b |
		          | turnA turnB |
		          turnA := a turn: aSelector.
		          turnB := b turn: aSelector.
		          turnA = turnB
			          ifTrue: [ (a length: aSelector) * turnA negated <= ((b length: aSelector) * turnB negated) ]
			          ifFalse: [ turnA < turnB ] ].
	sorted doWithIndex: [ :each :index | each moveTo: line + (index - 1 - (aGroup size - 1 / 2) * spacing) across: aSelector ]
]
