"
I route the edges of a tree as d3's links (`linkVertical`, `linkHorizontal`, `linkRadial`): each edge is one S-shaped cubic Bezier curve from the parent to the child, which leaves the parent and reaches the child along the direction of the tree, and turns halfway between them. My routes are made of control points (`LmEdgeRoute>>isBezier`), not of points the curve goes through. See `LmRouter` for loops and parallel edges.

```
   #vertical (top-down)      #horizontal (left-right)      #radial (radial tree)

          [p]                [p]                                    [c]
           |                    \_                                 /
        .--'--.                  '--.__                   ___..--'
       /        \                      '-->[c]        [p]--'
      v          v                                       \
     [c]        [c]                                       * root: links leave and
                                                            reach nodes along the rays
   control points of a link: start, start + half the way along the axis,
   end - half the way along the axis, end
```

## Examples

```
LmLinkRouter exampleTreeLinks.
LmLinkRouter exampleRadialLinks
```

## Design Rationale

- **Explicit control points rather than a spline through points.** A link must leave its parent along the tree, even when the child is far to the side; the Catmull-Rom curves of `LmSplineRouter` leave along the first segment, so the link would be a straight diagonal. Four control points give the d3 shape exactly, and the route still works with clipping, bounds and arrowheads: the last control segment is the tangent at the child.
- **`orientation: #auto` by default.** I pick `#radial` when the layout of the graph is radial (`LmLayout>>isRadial`), otherwise the axis the edges mostly follow, decided once per graph so that every link of a tree turns the same way. `#vertical`, `#horizontal` and `#radial` force it.
- **Radial links** put their middle control points on a circle around the root, midway between the radii of their ends, as d3 does; the root is the source no edge reaches.
- **Parallel edges** become links moved sideways by their offset (`pointsOf:offset:in:`), whatever `parallelEnds` says; a loop keeps its four points, which as control points make it round.

## Usage

1. Users give me to a graph (`LmGraph>>router:`) or choose `link` as the edge routing in the studio.
2. `LmLayoutEngine>>routeEdges` asks me for the points of the edges and marks their routes curved and Bezier, as `drawsCurves` and `drawsBezierCurves` answer true.

## Implementation Notes

- `routeEdges:in:` stores the axis and the center for the graph being routed: share me between graphs, but do not route two graphs with me at once.
- `LmLayoutMetrics` counts the bends and length of a Bezier route through its curve ends only (`LmLayoutMetrics>>pointsOf:in:`), so a link has no bend.
"
Class {
	#name : 'LmLinkRouter',
	#superclass : 'LmRouter',
	#instVars : [
		'orientation',
		'axis',
		'center'
	],
	#category : 'Laymina-Routing',
	#package : 'Laymina',
	#tag : 'Routing'
}

{ #category : 'examples' }
LmLinkRouter class >> exampleRadialLinks [
	"Inspect the routes of a small radial tree: they leave and reach the nodes along the rays from the root."

	<example>
	| graph result |
	graph := LmGraph new.
	graph layout: LmRadialTreeLayout new.
	graph router: self instanceDefault.
	graph nodes: #( #a #b #c #d #e ) extent: [ :each | 30 @ 20 ].
	#( #( #a #b ) #( #a #c ) #( #b #d ) #( #b #e ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	result := graph computeLayout.
	^ (graph edges collect: [ :each | result routeOf: each ]) inspect
]

{ #category : 'examples' }
LmLinkRouter class >> exampleTreeLinks [
	"Inspect the routes of a small top-down tree: each is one cubic curve, four control points, leaving the parent downward and reaching the child from above."

	<example>
	| graph result |
	graph := LmGraph new.
	graph layout: LmTreeLayout new.
	graph router: self instanceDefault.
	graph nodes: #( #a #b #c ) extent: [ :each | 30 @ 20 ].
	graph
		addEdgeFromModel: #a toModel: #b;
		addEdgeFromModel: #a toModel: #c.
	result := graph computeLayout.
	^ (graph edges collect: [ :each | result routeOf: each ]) inspect
]

{ #category : 'private' }
LmLinkRouter >> axisFor: aCollection in: aResult [
	"Answer the axis of the routes of the edges of aCollection: my orientation, or the one that fits the graph when it is #auto."

	^ orientation = #auto
		  ifTrue: [ self axisOf: aCollection in: aResult ]
		  ifFalse: [ orientation ]
]

{ #category : 'private' }
LmLinkRouter >> axisOf: aCollection in: aResult [
	"Answer #radial when the layout of the graph puts its nodes on circles around a root, otherwise #vertical or #horizontal, the axis along which the edges of aCollection mostly go."

	| along across |
	aResult graph layout isRadial ifTrue: [ ^ #radial ].
	along := 0.
	across := 0.
	aCollection do: [ :each |
		| vector |
		vector := (aResult absoluteBoundsOf: each target) floatCenter - (aResult absoluteBoundsOf: each source) floatCenter.
		along := along + vector y abs.
		across := across + vector x abs ].
	^ along >= across
		  ifTrue: [ #vertical ]
		  ifFalse: [ #horizontal ]
]

{ #category : 'private' }
LmLinkRouter >> centerOf: aCollection in: aResult [
	"Answer the center of a radial drawing of the edges of aCollection: that of a node no edge reaches, the root of the tree."

	| targets root |
	aCollection ifEmpty: [ ^ 0 @ 0 ].
	targets := aCollection collect: [ :each | each target ] as: IdentitySet.
	root := aCollection
		        detect: [ :each | (targets includes: each source) not ]
		        ifFound: [ :each | each source ]
		        ifNone: [ aCollection first source ].
	^ (aResult absoluteBoundsOf: root) floatCenter
]

{ #category : 'private' }
LmLinkRouter >> directionFrom: aSource to: aTarget [
	"Answer the unit vector along which a link leaves aSource for aTarget: along my axis, or along the ray from the center when my axis is #radial (toward aTarget when aSource is the center)."

	| vector |
	vector := axis = #vertical
		          ifTrue: [ 0 @ (aTarget y - aSource y) ]
		          ifFalse: [
			          axis = #horizontal
				          ifTrue: [ aTarget x - aSource x @ 0 ]
				          ifFalse: [ aSource - center ] ].
	vector r < 0.001 ifTrue: [ vector := aTarget - aSource ].
	vector r < 0.001 ifTrue: [ ^ 0 @ 1 ].
	^ vector / vector r
]

{ #category : 'testing' }
LmLinkRouter >> drawsBezierCurves [

	^ true
]

{ #category : 'testing' }
LmLinkRouter >> drawsCurves [

	^ true
]

{ #category : 'private' }
LmLinkRouter >> far [
	"Answer a distance longer than any node, to aim at a point outside a node when clipping a link to its border."

	^ 1.0e6
]

{ #category : 'initialization' }
LmLinkRouter >> initialize [

	super initialize.
	orientation := #auto
]

{ #category : 'private' }
LmLinkRouter >> linkFrom: aStart to: anEnd along: aDirection [
	"Answer the control points of an S-shaped link: it leaves aStart and reaches anEnd along aDirection, and turns halfway between them."

	| half |
	half := (anEnd - aStart dotProduct: aDirection) / 2.
	^ {
		  aStart.
		  (aStart + (aDirection * half)).
		  (anEnd - (aDirection * half)).
		  anEnd }
]

{ #category : 'accessing' }
LmLinkRouter >> orientation [

	^ orientation
]

{ #category : 'accessing' }
LmLinkRouter >> orientation: aSymbol [
	"Set the direction my links leave and reach their nodes: #vertical (top-down or bottom-up trees), #horizontal (left-right trees), #radial (along the rays from the root of a radial tree) or #auto (vertical or horizontal, whichever the edges of the graph mostly follow)."

	orientation := aSymbol
]

{ #category : 'routing' }
LmLinkRouter >> pointsOf: anEdge in: aResult [

	^ self pointsOf: anEdge offset: 0 @ 0 in: aResult
]

{ #category : 'private' }
LmLinkRouter >> pointsOf: anEdge offset: aVector in: aResult [
	"Answer the four control points of the link of anEdge, moved sideways by aVector when other edges join the same nodes."

	| source target sourceDirection targetDirection start end |
	source := (aResult absoluteBoundsOf: anEdge source) floatCenter + aVector.
	target := (aResult absoluteBoundsOf: anEdge target) floatCenter + aVector.
	sourceDirection := self directionFrom: source to: target.
	targetDirection := axis = #radial
		                   ifTrue: [ self directionFrom: target to: target + (target - center) ]
		                   ifFalse: [ sourceDirection ].
	start := self
		         clip: anEdge clippingSource
		         from: source
		         toward: source + (sourceDirection * self far)
		         in: aResult.
	end := self
		       clip: anEdge clippingTarget
		       from: target
		       toward: target - (targetDirection * self far)
		       in: aResult.
	^ axis = #radial
		  ifTrue: [
			  self
				  radialLinkFrom: start
				  along: sourceDirection
				  to: end
				  along: targetDirection ]
		  ifFalse: [ self linkFrom: start to: end along: sourceDirection ]
]

{ #category : 'private' }
LmLinkRouter >> radialLinkFrom: aStart along: aStartDirection to: anEnd along: anEndDirection [
	"Answer the control points of a link of a radial tree: it leaves aStart along aStartDirection and reaches anEnd along anEndDirection, its control points on a circle around the center midway between them."

	| radius |
	radius := (aStart - center) r + (anEnd - center) r / 2.
	^ {
		  aStart.
		  ((aStart - center) r < 0.001
			   ifTrue: [ aStart + (aStartDirection * radius) ]
			   ifFalse: [ center + (aStartDirection * radius) ]).
		  (center + (anEndDirection * radius)).
		  anEnd }
]

{ #category : 'routing' }
LmLinkRouter >> routeEdges: aCollection in: aResult [
	"Decide the axis of my links for the whole graph, then route its edges."

	axis := self axisFor: aCollection in: aResult.
	axis = #radial ifTrue: [ center := self centerOf: aCollection in: aResult ].
	^ super routeEdges: aCollection in: aResult
]
