"
I am the root of edge routers: once every node of a graph is placed, I compute the points of every edge in graph coordinates. I handle what all routers share: a loop goes around a corner of its node, routed after the other edges: the corner whose quarter of the node the fewest of their ends touch, the top right one on a tie (the bottom right one when the layers of a layered layout are columns, so it stays in its layer); all the loops of a node share its corner, or on its right side (below it with columns) with `loopStyle: #side`, growing with its rank (`loopSize`), and edges joining the same two nodes are drawn apart, `parallelSpacing` from each other, in one of three styles (`parallelEnds:`). A subclass routes a single edge in `pointsOf:in:`.

```
   #corner loop (default)   #side loop (rank 1, 2)   parallel edges a -> b, fanned
         +--+                       +---+                ___
     +---|-+|                  [a]-+  |            [a] /___\ [b]
     | a   |<+                     +-----+         parallelSpacing apart
     +-----+
   leaves the top, comes back on the right (as dot): the arrowhead stands apart
   from the start; a subclass routes a single edge (pointsOf:in:)
```

Edges a -> b in the three styles of `parallelEnds:`:

```
   #clipped (default)      #shared                 #spread
   +-------+               +-------+               +-------+
   |   a   |               |   a   |               |   a   |
   +-------+               +-------+               +-------+
      |||                      *                     | | |
     / | \                   / | \                   | | |
     \ | /                   \ | /                   | | |
      |||                      *                     | | |
   +-------+               +-------+               +-------+
   |   b   |               |   b   |               |   b   |
   +-------+               +-------+               +-------+
   bent apart in the       one start, one end,     straight, each with its
   middle, ends close      bent apart (dot)        own ends; closer when
                                                   the node is too narrow
```

## Examples

```
LmRouter exampleLoopsAndParallelEdges.
LmPolylineRouter exampleLongEdge.
LmRouter exampleCompoundEdge
```

## Design Rationale

- Routing is a separate, pluggable step: layouts only give hints (waypoints), so any router can follow any layout.
- Routes are clipped to node rectangles so lines stop at node borders. An edge with a head or tail container (`LmEdge>>headContainer:`, dot's lhead and ltail) stops at the border of that container instead, on the line aimed at its node inside (`sourcePointOf:toward:in:`, `targetPointOf:toward:in:`, `clip:from:toward:`); a container holding both ends is ignored, as in dot.
- I work on absolute bounds so edges across levels are routed like the others.
- A corner loop is five points, a polyline; a router drawing Bezier curves (`drawsBezierCurves`) gets the same loop as one cubic curve, its control points pulled out along the two borders it leaves and reaches. Its ends stay on the node, at most half its width or height from the corner, so loops on small nodes do not leave them.

## Usage

1. Users give a router to a graph with `LmGraph>>router:` (an `LmStraightRouter` by default).
2. `LmLayoutEngine>>routeEdges` sends `routeEdges:in:` once per computation.

Routers hold only their settings (loop size and style, parallel spacing and ends) and can be shared.
"
Class {
	#name : 'LmRouter',
	#superclass : 'Object',
	#instVars : [
		'loopSize',
		'parallelSpacing',
		'parallelEnds',
		'loopStyle'
	],
	#category : 'Laymina-Routing',
	#package : 'Laymina',
	#tag : 'Routing'
}

{ #category : 'examples' }
LmRouter class >> exampleCompoundEdge [
	"Inspect the routes of two edges from a to b, b being inside the container x: one ends at b, the other at the border of x (its head container, dot's lhead)."

	<example>
	| graph x clipped result |
	graph := LmGraph new.
	graph router: self instanceDefault.
	graph addNode: #a extent: 30 @ 20.
	x := graph addNode: #x extent: 10 @ 10.
	graph addNode: #b extent: 30 @ 20 in: x.
	graph addEdgeFromModel: #a toModel: #b.
	clipped := graph addEdgeFromModel: #a toModel: #b.
	clipped headContainer: x.
	result := graph computeLayout.
	^ (graph edges collect: [ :each | result absolutePointsOf: each ]) inspect
]

{ #category : 'examples' }
LmRouter class >> exampleLoopsAndParallelEdges [
	"Inspect the routes of two nodes joined by three parallel edges, the first node having two loops."

	<example>
	| graph result |
	graph := LmGraph new.
	graph layout: (LmHorizontalLineLayout new
		 gap: 60;
		 yourself).
	graph router: self instanceDefault.
	graph nodes: #( #a #b ) extent: [ :each | 30 @ 20 ].
	3 timesRepeat: [ graph addEdgeFromModel: #a toModel: #b ].
	2 timesRepeat: [ graph addEdgeFromModel: #a toModel: #a ].
	result := graph computeLayout.
	^ (graph edges collect: [ :each | result routeOf: each ]) inspect
]

{ #category : 'instances' }
LmRouter class >> instanceDefault [
	"A router with the default loop size and spacing; an abstract class answers its first concrete subclass."

	<sampleInstance>
	^ self isAbstract
		  ifTrue: [ (self allSubclasses reject: [ :each | each isAbstract ]) first new ]
		  ifFalse: [ self new ]
]

{ #category : 'testing' }
LmRouter class >> isAbstract [

	^ self == LmRouter
]

{ #category : 'private' }
LmRouter >> bundlesOf: aCollection [
	"Group the edges joining the same two nodes, in either direction, keeping the order of their first edge."

	| bundles index |
	bundles := OrderedCollection new.
	index := IdentityDictionary new.
	aCollection do: [ :each |
		| bundle |
		bundle := (index at: each source ifAbsent: [ IdentityDictionary new ]) at: each target ifAbsent: [
			          | newBundle |
			          newBundle := OrderedCollection new.
			          bundles add: newBundle.
			          (index at: each source ifAbsentPut: [ IdentityDictionary new ]) at: each target put: newBundle.
			          (index at: each target ifAbsentPut: [ IdentityDictionary new ]) at: each source put: newBundle.
			          newBundle ].
		bundle add: each ].
	^ bundles
]

{ #category : 'private' }
LmRouter >> clip: aRectangle from: anInnerPoint toward: aPoint [
	"Answer where the segment from anInnerPoint, inside aRectangle, to aPoint leaves aRectangle; aPoint itself when it lies inside."

	| delta scale |
	delta := aPoint - anInnerPoint.
	delta isZero ifTrue: [ ^ anInnerPoint ].
	scale := 1.
	delta x > 0 ifTrue: [ scale := scale min: aRectangle right - anInnerPoint x / delta x ].
	delta x < 0 ifTrue: [ scale := scale min: anInnerPoint x - aRectangle left / delta x negated ].
	delta y > 0 ifTrue: [ scale := scale min: aRectangle bottom - anInnerPoint y / delta y ].
	delta y < 0 ifTrue: [ scale := scale min: anInnerPoint y - aRectangle top / delta y negated ].
	^ anInnerPoint + (delta * scale)
]

{ #category : 'private' }
LmRouter >> clip: aNode from: anInnerPoint toward: aPoint in: aResult [
	"Answer where the half-line from anInnerPoint toward aPoint leaves the shape of aNode: its circle when it is drawn as one (a circle packing), its box otherwise."

	| bounds |
	bounds := aResult absoluteBoundsOf: aNode.
	^ (aResult isCircle: aNode)
		  ifTrue: [ self clipCircle: bounds from: anInnerPoint toward: aPoint ]
		  ifFalse: [ self clip: bounds from: anInnerPoint toward: aPoint ]
]

{ #category : 'private' }
LmRouter >> clip: aRectangle toward: aPoint [
	"Answer where the segment from the center of aRectangle to aPoint leaves aRectangle; aPoint itself when it lies inside."

	^ self clip: aRectangle from: aRectangle floatCenter toward: aPoint
]

{ #category : 'private' }
LmRouter >> clipCircle: aRectangle from: anInnerPoint toward: aPoint [
	"Answer where the half-line from anInnerPoint toward aPoint leaves the circle inscribed in aRectangle; anInnerPoint itself when it is aPoint or outside the circle."

	| center radius direction offset b c t |
	center := aRectangle floatCenter.
	radius := (aRectangle width min: aRectangle height) / 2.
	direction := aPoint - anInnerPoint.
	direction r isZero ifTrue: [ ^ anInnerPoint ].
	direction := direction / direction r.
	offset := anInnerPoint - center.
	b := offset dotProduct: direction.
	c := (offset dotProduct: offset) - radius squared.
	c > 0 ifTrue: [ ^ anInnerPoint ].
	t := b negated + (b squared - c) sqrt.
	^ anInnerPoint + (direction * t)
]

{ #category : 'accessing' }
LmRouter >> copySettingsFrom: aRouter [
	"Draw loops and parallel edges as aRouter does."

	loopSize := aRouter loopSize.
	loopStyle := aRouter loopStyle.
	parallelSpacing := aRouter parallelSpacing.
	parallelEnds := aRouter parallelEnds
]

{ #category : 'private' }
LmRouter >> cornerLoopOf: aRectangle size: aNumber corner: aPoint startingAcross: aBoolean [
	"Answer a loop of aNumber around the corner aPoint of aRectangle (signs of its offset from the center: 1 @ -1 is the top right corner). It leaves the top or bottom side and reaches the left or right one, or, when aBoolean, leaves the left or right side and reaches the top or bottom one. It reaches aNumber / 2 beyond the node on both sides; its ends stay on the node, at most half its width or height from the corner."

	| out inX inY corner sx sy |
	out := aNumber / 2.
	inX := out min: aRectangle width / 2.
	inY := out min: aRectangle height / 2.
	sx := aPoint x.
	sy := aPoint y.
	corner := (sx > 0
		           ifTrue: [ aRectangle right ]
		           ifFalse: [ aRectangle left ]) @ (sy > 0
		           ifTrue: [ aRectangle bottom ]
		           ifFalse: [ aRectangle top ]).
	^ aBoolean
		  ifTrue: [
			  {
				  (corner x @ (corner y - (sy * inY))).
				  (corner x + (sx * out) @ (corner y - (sy * inY))).
				  (corner x + (sx * out) @ (corner y + (sy * out))).
				  (corner x - (sx * inX) @ (corner y + (sy * out))).
				  (corner x - (sx * inX) @ corner y) } ]
		  ifFalse: [
			  {
				  (corner x - (sx * inX) @ corner y).
				  (corner x - (sx * inX) @ (corner y + (sy * out))).
				  (corner x + (sx * out) @ (corner y + (sy * out))).
				  (corner x + (sx * out) @ (corner y - (sy * inY))).
				  (corner x @ (corner y - (sy * inY))) } ]
]

{ #category : 'private' }
LmRouter >> count: aPoint from: aCenter in: aDictionary [
	"Count aPoint in the corners of aDictionary (signs -> count) whose quarter, seen from aCenter, it lies in; a point on a middle line counts for both quarters it touches."

	aDictionary keysDo: [ :corner |
		(aPoint x - aCenter x * corner x >= 0 and: [ aPoint y - aCenter y * corner y >= 0 ]) ifTrue: [
			aDictionary at: corner put: (aDictionary at: corner) + 1 ] ]
]

{ #category : 'testing' }
LmRouter >> drawsBezierCurves [
	"Answer whether the points of my routes are the control points of cubic Bezier segments (LmEdgeRoute>>bezier:) rather than points a curve or a polyline goes through."

	^ false
]

{ #category : 'testing' }
LmRouter >> drawsCurves [
	"Answer whether my routes are drawn as curves through their points rather than straight segments."

	^ false
]

{ #category : 'private' }
LmRouter >> end: aRectangle from: anInnerPoint toward: aPoint for: anEdge in: aResult [
	"Answer where a route of anEdge leaves aRectangle heading for aPoint. Out of a layered layout, where the line from anInnerPoint does (clip:from:toward:). In a layered layout (LmLayout>>layerAxis), when aPoint lies beyond aRectangle across the layers, on the border facing it, as dot's ports: where that line meets the border, kept a little inside its ends. Clipped on the line, a route heading for a point far aside would leave through a side of the node and run along its layer over its neighbors; leaving through the facing border, it crosses the gap between layers instead."

	| axis across along border crossing low high margin |
	axis := self layerAxisOf: anEdge in: aResult.
	axis ifNil: [ ^ self clip: aRectangle from: anInnerPoint toward: aPoint ].
	across := axis y @ axis x.
	along := aPoint - anInnerPoint dotProduct: axis.
	border := along > 0
		          ifTrue: [ aRectangle corner dotProduct: axis ]
		          ifFalse: [ aRectangle origin dotProduct: axis ].
	(aPoint dotProduct: axis) - border * along sign > 0 ifFalse: [ ^ self clip: aRectangle from: anInnerPoint toward: aPoint ].
	crossing := (anInnerPoint dotProduct: across)
	            + ((aPoint - anInnerPoint dotProduct: across) * (border - (anInnerPoint dotProduct: axis)) / along).
	low := aRectangle origin dotProduct: across.
	high := aRectangle corner dotProduct: across.
	margin := high - low / 4 min: 6.
	crossing := (crossing max: low + margin) min: high - margin.
	^ axis * border + (across * crossing)
]

{ #category : 'initialization' }
LmRouter >> initialize [

	super initialize.
	loopSize := 20.
	loopStyle := #corner.
	parallelSpacing := 12.
	parallelEnds := #clipped
]

{ #category : 'private' }
LmRouter >> is: aPoint between: aStart and: anEnd [
	"Answer whether aPoint lies on the same horizontal or vertical line as aStart and anEnd, so that it is no corner of a route going from aStart to anEnd through it."

	^ (aStart x = aPoint x and: [ aPoint x = anEnd x ]) or: [ aStart y = aPoint y and: [ aPoint y = anEnd y ] ]
]

{ #category : 'private' }
LmRouter >> is: aPoint within: aRectangle [
	"Answer whether aPoint lies in aRectangle or on its border. Points are not magnitudes, so between:and: does not apply."

	^ aPoint >= aRectangle origin and: [ aPoint <= aRectangle corner ]
]

{ #category : 'private' }
LmRouter >> layerAxisOf: anEdge in: aResult [
	"Answer the axis across the layers of the layout drawing anEdge (the effective layout of the deepest container holding both its ends), or nil when that layout is not layered."

	^ (anEdge source commonContainerWith: anEdge target) effectiveLayout layerAxis
]

{ #category : 'private' }
LmRouter >> loopCornerOf: aNode among: aDictionary in: aResult [
	"Answer the corner of aNode its loops go around, as the signs of its offset from the center (1 @ -1 for the top right one): the one whose quarter of the node holds the fewest ends of the routes in aDictionary (edge -> points), the default corner on a tie: top right, or bottom right when the layers of the layout are columns."

	| center counts corners |
	center := (aResult absoluteBoundsOf: aNode) floatCenter.
	counts := Dictionary new.
	corners := (self loopsGoBelowIn: aResult)
		           ifTrue: [
			           {
				           (1 @ 1).
				           (-1 @ 1).
				           (1 @ -1).
				           (-1 @ -1) } ]
		           ifFalse: [
			           {
				           (1 @ -1).
				           (-1 @ -1).
				           (1 @ 1).
				           (-1 @ 1) } ].
	corners do: [ :each | counts at: each put: 0 ].
	aDictionary keysAndValuesDo: [ :edge :route |
		edge source == aNode ifTrue: [ self count: route first from: center in: counts ].
		edge target == aNode ifTrue: [ self count: route last from: center in: counts ] ].
	^ corners inject: corners first into: [ :best :each |
		  (counts at: each) < (counts at: best)
			  ifTrue: [ each ]
			  ifFalse: [ best ] ]
]

{ #category : 'private' }
LmRouter >> loopPointsOf: anEdge rank: anInteger corner: aPoint in: aResult [
	"Answer a loop beside the node of anEdge: around its corner aPoint (signs of its offset from the center), or on one side as loopStyle says (its right, below it when the layers of the layout are columns, LmLayout>>layerAxis). Loops of the same node get bigger with their rank. A router drawing Bezier curves gets one cubic curve: its two ends and two control points."

	| bounds size below points |
	bounds := aResult absoluteBoundsOf: anEdge source.
	size := loopSize * anInteger.
	below := self loopsGoBelowIn: aResult.
	loopStyle = #side ifTrue: [ ^ self sideLoopOf: bounds size: size below: below ].
	points := self
		          cornerLoopOf: bounds
		          size: size
		          corner: aPoint
		          startingAcross: below.
	self drawsBezierCurves ifFalse: [ ^ points ].
	^ {
		  points first.
		  (points first + (points second - points first * 2)).
		  (points last + (points fourth - points last * 2)).
		  points last }
]

{ #category : 'accessing' }
LmRouter >> loopSize [

	^ loopSize
]

{ #category : 'accessing' }
LmRouter >> loopSize: aNumber [

	loopSize := aNumber
]

{ #category : 'accessing' }
LmRouter >> loopStyle [

	^ loopStyle
]

{ #category : 'accessing' }
LmRouter >> loopStyle: aSymbol [
	"Set how loops are drawn: #corner (the default, as dot: leaving one border of the node and coming back on the next one around a corner, so that the arrowhead is apart from the start) or #side (leaving and reaching the same border)."

	loopStyle := aSymbol
]

{ #category : 'private' }
LmRouter >> loopsGoBelowIn: aResult [
	"Answer whether loops go below their node rather than on its right: when the layers of the layout are columns, so that loops stay in their layer, out of the gaps the edges cross."

	^ aResult graph layout layerAxis = (1 @ 0)
]

{ #category : 'accessing' }
LmRouter >> parallelEnds [

	^ parallelEnds
]

{ #category : 'accessing' }
LmRouter >> parallelEnds: aSymbol [
	"Set where edges joining the same two nodes meet their nodes: #clipped (each bends through its own middle point and is clipped toward it, so the ends are close), #shared (they all start at one point and end at one point, spread only in the middle, as in dot) or #spread (each runs straight, parallelSpacing apart from the next, with its own ends)."

	parallelEnds := aSymbol
]

{ #category : 'accessing' }
LmRouter >> parallelSpacing [

	^ parallelSpacing
]

{ #category : 'accessing' }
LmRouter >> parallelSpacing: aNumber [

	parallelSpacing := aNumber
]

{ #category : 'routing' }
LmRouter >> pointsOf: anEdge in: aResult [
	"Answer the points of anEdge when no other edge joins the same nodes."

	^ self subclassResponsibility
]

{ #category : 'private' }
LmRouter >> pointsOf: anEdge offset: aVector in: aResult [
	"Answer the route of anEdge in a bundle of parallel edges, moved sideways by aVector."

	| source target middle |
	aVector isZero ifTrue: [ ^ self pointsOf: anEdge in: aResult ].
	source := (aResult absoluteBoundsOf: anEdge source) floatCenter.
	target := (aResult absoluteBoundsOf: anEdge target) floatCenter.
	middle := source + target / 2 + aVector.
	parallelEnds = #shared ifTrue: [
		^ {
			  (self sourcePointOf: anEdge toward: target in: aResult).
			  middle.
			  (self targetPointOf: anEdge toward: source in: aResult) } ].
	parallelEnds = #spread ifTrue: [
		^ {
			  (self
				   clip: anEdge clippingSource
				   from: source + aVector
				   toward: target + aVector
				   in: aResult).
			  (self
				   clip: anEdge clippingTarget
				   from: target + aVector
				   toward: source + aVector
				   in: aResult) } ].
	^ self pointsOf: anEdge through: middle in: aResult
]

{ #category : 'private' }
LmRouter >> pointsOf: anEdge through: aPoint in: aResult [
	"Answer a route of anEdge bent at aPoint."

	^ {
		  (self sourcePointOf: anEdge toward: aPoint in: aResult).
		  aPoint.
		  (self targetPointOf: anEdge toward: aPoint in: aResult) }
]

{ #category : 'private' }
LmRouter >> route: aBundle into: aDictionary in: aResult [

	| first direction normal count spacing |
	aBundle size = 1 ifTrue: [ ^ aDictionary at: aBundle first put: (self pointsOf: aBundle first in: aResult) ].
	first := aBundle first.
	direction := (aResult absoluteBoundsOf: first target) floatCenter - (aResult absoluteBoundsOf: first source) floatCenter.
	normal := direction isZero
		          ifTrue: [ 0 @ 1 ]
		          ifFalse: [ direction normal ].
	count := aBundle size.
	spacing := parallelEnds = #spread
		           ifTrue: [ self spacingOf: aBundle across: normal in: aResult ]
		           ifFalse: [ parallelSpacing ].
	aBundle doWithIndex: [ :each :index |
		aDictionary at: each put: (self pointsOf: each offset: normal * (index - 1 - (count - 1 / 2) * spacing) in: aResult) ]
]

{ #category : 'routing' }
LmRouter >> routeEdges: aCollection in: aResult [
	"Answer an IdentityDictionary mapping each edge of aCollection to the points of its route, in graph coordinates. Edges joining the same two nodes are fanned apart. Loops are routed last, around the corner of their node where the other edges leave or reach it the least."

	| points bundles |
	points := IdentityDictionary new.
	bundles := self bundlesOf: aCollection.
	bundles do: [ :bundle | bundle first isLoop ifFalse: [ self route: bundle into: points in: aResult ] ].
	bundles do: [ :bundle |
		bundle first isLoop ifTrue: [
			| corner |
			corner := self loopCornerOf: bundle first source among: points in: aResult.
			bundle doWithIndex: [ :each :index |
				points at: each put: (self
					 loopPointsOf: each
					 rank: index
					 corner: corner
					 in: aResult) ] ] ].
	^ points
]

{ #category : 'private' }
LmRouter >> sideLoopOf: aRectangle size: aNumber below: aBoolean [
	"Answer a loop of aNumber leaving and reaching the right side of aRectangle around its middle, or its bottom side when aBoolean."

	| center half |
	center := aRectangle floatCenter.
	half := aNumber / 2.
	^ aBoolean
		  ifTrue: [
			  {
				  (center x - half @ aRectangle bottom).
				  (center x - half @ (aRectangle bottom + aNumber)).
				  (center x + half @ (aRectangle bottom + aNumber)).
				  (center x + half @ aRectangle bottom) } ]
		  ifFalse: [
			  {
				  (aRectangle right @ (center y - half)).
				  (aRectangle right + aNumber @ (center y - half)).
				  (aRectangle right + aNumber @ (center y + half)).
				  (aRectangle right @ (center y + half)) } ]
]

{ #category : 'private' }
LmRouter >> sourcePointOf: anEdge toward: aPoint in: aResult [
	"Answer where the route of anEdge starts, heading for aPoint: on the border of its source, or of its tail container (LmEdge>>clippingSource), on the line from the center of its source; in a layered layout, on the border facing aPoint across the layers (see end:from:toward:for:in:). A source drawn as a ring sector (a sunburst) starts the route at its centroid; a source or tail container drawn as a circle (a circle packing), on that circle."

	| center |
	(aResult arcOf: anEdge source) ifNotNil: [ :arc | ^ arc centroid ].
	center := (aResult absoluteBoundsOf: anEdge source) floatCenter.
	(aResult isCircle: anEdge clippingSource) ifTrue: [
		^ self clipCircle: (aResult absoluteBoundsOf: anEdge clippingSource) from: center toward: aPoint ].
	^ self
		  end: (aResult absoluteBoundsOf: anEdge clippingSource)
		  from: center
		  toward: aPoint
		  for: anEdge
		  in: aResult
]

{ #category : 'private' }
LmRouter >> spacingOf: aBundle across: aNormal in: aResult [
	"Answer the distance between the straight edges of aBundle: parallelSpacing, made smaller when the bundle would not fit across its narrower node."

	| room |
	room := {
		        aBundle first source.
		        aBundle first target } inject: Float infinity into: [ :min :each |
			        | extent |
			        extent := (aResult absoluteBoundsOf: each) extent.
			        min min: aNormal x abs * extent x + (aNormal y abs * extent y) ].
	^ parallelSpacing min: room / aBundle size
]

{ #category : 'private' }
LmRouter >> targetPointOf: anEdge toward: aPoint in: aResult [
	"Answer where the route of anEdge ends, coming from aPoint: on the border of its target, or of its head container (LmEdge>>clippingTarget), on the line to the center of its target; in a layered layout, on the border facing aPoint across the layers (see end:from:toward:for:in:). A target drawn as a ring sector (a sunburst) ends the route at its centroid; a target or head container drawn as a circle (a circle packing), on that circle."

	| center |
	(aResult arcOf: anEdge target) ifNotNil: [ :arc | ^ arc centroid ].
	center := (aResult absoluteBoundsOf: anEdge target) floatCenter.
	(aResult isCircle: anEdge clippingTarget) ifTrue: [
		^ self clipCircle: (aResult absoluteBoundsOf: anEdge clippingTarget) from: center toward: aPoint ].
	^ self
		  end: (aResult absoluteBoundsOf: anEdge clippingTarget)
		  from: center
		  toward: aPoint
		  for: anEdge
		  in: aResult
]

{ #category : 'private' }
LmRouter >> waypointsOf: anEdge outsideItsContainersIn: aResult [
	"Answer the absolute waypoints of anEdge without those at its start inside its tail container and those at its end inside its head container, borders included (the bends of a layout taking the containers as clusters)."

	| hints |
	hints := (aResult absoluteWaypointsOf: anEdge) asOrderedCollection.
	anEdge clippingSource == anEdge source ifFalse: [
		| bounds |
		bounds := aResult absoluteBoundsOf: anEdge clippingSource.
		[ hints isNotEmpty and: [ self is: hints first within: bounds ] ] whileTrue: [ hints removeFirst ] ].
	anEdge clippingTarget == anEdge target ifFalse: [
		| bounds |
		bounds := aResult absoluteBoundsOf: anEdge clippingTarget.
		[ hints isNotEmpty and: [ self is: hints last within: bounds ] ] whileTrue: [ hints removeLast ] ].
	^ hints asArray
]

{ #category : 'private' }
LmRouter >> withoutStraightPoints: aCollection [
	"Answer the points of aCollection without repeated points and without those in the middle of a straight line, which are no corners."

	| points |
	points := OrderedCollection new.
	aCollection do: [ :each |
		(points isNotEmpty and: [ points last = each ]) ifFalse: [
			(points size >= 2 and: [ self is: points last between: (points at: points size - 1) and: each ]) ifTrue: [ points removeLast ].
			points add: each ] ].
	^ points asArray
]
