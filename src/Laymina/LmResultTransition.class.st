"
I am the passage from one `LmLayoutResult` to another, at a time `t` between 0 (the first result) and 1 (the second): the bounds of the nodes, their opacity and the points of the edges at `t`, as plain values, so a toolkit can animate a change of layout, of parameter or of graph by asking me at each frame.

```
   from (t = 0)          t = 0.5              to (t = 1)
   +--+                    +--+                        +--+
   |a |----+b          |a |--+b   c (faint)      |a |--+b   c
   +--+                    +--+                        +--+
   a and b move halfway; c, only in to, fades in; a node only in from fades out
```

## Examples

```
LmResultTransition exampleAddedNode
```

## Design Rationale

- **Nodes are matched by model**, as `LmGraph>>computeLayoutFrom:` matches them: the two results usually belong to two graphs built from the same domain. A node in both moves; a node in one only stays where that result put it and fades (`opacityOfModel:at:`).
- **Relative bounds are interpolated** (`boundsOfModel:at:`), as the results store them, so children move with their parent and a compound node grows or shrinks; absolute bounds add the origins of the parents at the same `t`. A node whose parent changed is placed in its parent of the second result.
- **Edges are matched by the models of their ends**, the n-th edge from a to b in one result with the n-th in the other (`edgePairs`). Their routes are resampled to the same number of points, evenly along their length, then interpolated point by point in graph coordinates; a curved route is followed through its points. An edge in one result only keeps its route and fades.
- I compute nothing in advance but the edge pairs: a frame asks only for what it draws.

## Usage

1. `LmResultTransition from: oldResult to: newResult`.
2. At each frame, for `t` in [0, 1] (eased or not, my caller decides): `models`, `absoluteBoundsOfModel:at:`, `opacityOfModel:at:`, and for each of `edgePairs`, `absolutePointsOf:at:` and `opacityOf:at:`; `extentAt:` for the whole drawing.

## Invariants and Assumptions

- At `t` = 0 and 1 I answer exactly the bounds and points of the first and second result for the nodes and edges they hold.
- Models identify nodes in both graphs (`LmGraph>>nodeFor:`).
"
Class {
	#name : 'LmResultTransition',
	#superclass : 'Object',
	#instVars : [
		'from',
		'to',
		'edgePairs'
	],
	#category : 'Laymina-Result',
	#package : 'Laymina',
	#tag : 'Result'
}

{ #category : 'examples' }
LmResultTransition class >> exampleAddedNode [
	"Inspect the absolute bounds and opacity of each node halfway from a small tree to the same tree with one more node, laid out from the first."

	<example>
	| graph first second transition |
	graph := LmGraph new.
	graph nodes: #( #a #b #c ) extent: [ :each | 40 @ 20 ].
	graph
		addEdgeFromModel: #a toModel: #b;
		addEdgeFromModel: #a toModel: #c.
	graph layout: LmTreeLayout new.
	first := graph computeLayout.
	graph := LmGraph new.
	graph nodes: #( #a #b #c #d ) extent: [ :each | 40 @ 20 ].
	graph
		addEdgeFromModel: #a toModel: #b;
		addEdgeFromModel: #a toModel: #c;
		addEdgeFromModel: #a toModel: #d.
	graph layout: LmTreeLayout new.
	second := graph computeLayoutFrom: first.
	transition := self from: first to: second.
	^ (transition models collect: [ :each |
		   each -> {
			   (transition absoluteBoundsOfModel: each at: 0.5).
			   (transition opacityOfModel: each at: 0.5) } ]) inspect
]

{ #category : 'instance creation' }
LmResultTransition class >> from: aResult to: anotherResult [
	"Answer the transition from aResult (t = 0) to anotherResult (t = 1)."

	^ self new setFrom: aResult to: anotherResult
]

{ #category : 'accessing' }
LmResultTransition >> absoluteBoundsOfModel: aModel at: t [
	"Answer the bounds of the node of aModel in graph coordinates at t: its bounds relative to its parent, moved by the origin of its parent at t (its parent in the second result when it holds the node). A node in one result only, below a node in both, comes out of that node or goes into it (anchoredBoundsOfModel:at:)."

	| node parent |
	(self anchorOf: aModel) ifNotNil: [ ^ self anchoredBoundsOfModel: aModel at: t ].
	node := (self nodeOf: aModel in: to) ifNil: [ self nodeOf: aModel in: from ].
	parent := node parent.
	^ (self boundsOfModel: aModel at: t) translateBy: (self originOf: parent at: t)
]

{ #category : 'accessing' }
LmResultTransition >> absolutePointsOf: aPair at: t [
	"Answer the points of the edge of aPair (see edgePairs) in graph coordinates at t: both routes resampled to as many points, evenly along their length, and each point on its way; the route of the only edge when the other is nil, and exactly the routes of the results at t = 0 and 1."

	| old new count |
	aPair first ifNil: [ ^ to absolutePointsOf: aPair second ].
	aPair second ifNil: [ ^ from absolutePointsOf: aPair first ].
	old := from absolutePointsOf: aPair first.
	new := to absolutePointsOf: aPair second.
	t = 0 ifTrue: [ ^ old ].
	t = 1 ifTrue: [ ^ new ].
	count := old size max: new size.
	old := self resample: old to: count.
	new := self resample: new to: count.
	^ (1 to: count) collect: [ :index | self between: (old at: index) and: (new at: index) at: t ]
]

{ #category : 'private' }
LmResultTransition >> anchorOf: aModel [
	"Answer the model of the nearest ancestor of the node of aModel, held by one result only, that the other result holds too (the node it collapses into or expands from), or nil."

	| node other |
	node := self nodeOf: aModel in: to.
	other := from.
	(node isNotNil and: [ (self nodeOf: aModel in: from) isNotNil ]) ifTrue: [ ^ nil ].
	node ifNil: [
		node := self nodeOf: aModel in: from.
		other := to ].
	node ancestorsDo: [ :each | (each isGraph not and: [ (self nodeOf: each model in: other) isNotNil ]) ifTrue: [ ^ each model ] ].
	^ nil
]

{ #category : 'private' }
LmResultTransition >> anchoredBoundsOfModel: aModel at: t [
	"Answer the bounds, in graph coordinates, of the node of aModel held by one result only and below a node held by both (anchorOf:): it comes out of the center of that node, or goes into it."

	| anchor |
	anchor := self anchorOf: aModel.
	(self nodeOf: aModel in: to) ifNil: [
		^ self rectangle: (from absoluteBoundsOfModel: aModel) to: ((to absoluteBoundsOfModel: anchor) center extent: 0 @ 0) at: t ].
	^ self rectangle: ((from absoluteBoundsOfModel: anchor) center extent: 0 @ 0) to: (to absoluteBoundsOfModel: aModel) at: t
]

{ #category : 'private' }
LmResultTransition >> between: aNumber and: anotherNumber at: t [
	"Answer the value t of the way from aNumber (or a Point) to anotherNumber."

	^ aNumber + (anotherNumber - aNumber * t)
]

{ #category : 'accessing' }
LmResultTransition >> boundsOfModel: aModel at: t [
	"Answer the bounds of the node of aModel relative to its parent at t: on the way from its bounds in the first result to those in the second when both hold it; for a node in one result only, where it comes out of or goes into the node it is below (anchoredBoundsOfModel:at:), else where the result holding it puts it."

	| old new |
	old := self nodeOf: aModel in: from.
	new := self nodeOf: aModel in: to.
	(old isNil or: [ new isNil ]) ifTrue: [
		(self anchorOf: aModel) ifNotNil: [
			^ (self anchoredBoundsOfModel: aModel at: t) translateBy: (self originOf: (new ifNil: [ old ]) parent at: t) negated ] ].
	new ifNil: [ ^ from boundsOf: old ].
	old ifNil: [ ^ to boundsOf: new ].
	^ self rectangle: (from boundsOf: old) to: (to boundsOf: new) at: t
]

{ #category : 'private' }
LmResultTransition >> computeEdgePairs [

	| olds pairs |
	olds := Dictionary new.
	from graph edges do: [ :each |
		(from showsEdge: each) ifTrue: [ (olds at: (self keyOf: each) ifAbsentPut: [ OrderedCollection new ]) add: each ] ].
	pairs := OrderedCollection new.
	to graph edges do: [ :each |
		(to showsEdge: each) ifTrue: [
			| matches |
			matches := olds at: (self keyOf: each) ifAbsent: [ #(  ) ].
			pairs add: {
				(matches ifEmpty: [ nil ] ifNotEmpty: [ matches removeFirst ]).
				each } ] ].
	from graph edges do: [ :each |
		((olds at: (self keyOf: each) ifAbsent: [ #(  ) ]) includes: each) ifTrue: [
			pairs add: {
				each.
				nil } ] ].
	^ pairs asArray
]

{ #category : 'accessing' }
LmResultTransition >> edgePairs [
	"Answer the shown edges as pairs { edge of the first result or nil. edge of the second result or nil }: the n-th edge between the nodes of two models in one result is paired with the n-th in the other. Pairs follow the edges of the second graph, then the edges only in the first."

	^ edgePairs ifNil: [ edgePairs := self computeEdgePairs ]
]

{ #category : 'accessing' }
LmResultTransition >> extentAt: t [
	"Answer the extent of the whole drawing at t."

	^ self between: from extent and: to extent at: t
]

{ #category : 'accessing' }
LmResultTransition >> from [
	"Answer the result I start from (t = 0)."

	^ from
]

{ #category : 'private' }
LmResultTransition >> keyOf: anEdge [

	^ {
		  anEdge source model.
		  anEdge target model }
]

{ #category : 'accessing' }
LmResultTransition >> models [
	"Answer the models of the nodes I show: those of the second result, in the order of its graph, then those only in the first."

	| models |
	models := OrderedCollection new.
	to graph nodes do: [ :each | models add: each model ].
	from graph nodes do: [ :each | (to graph includesModel: each model) ifFalse: [ models add: each model ] ].
	^ models asArray
]

{ #category : 'private' }
LmResultTransition >> nodeOf: aModel in: aResult [

	^ aResult graph nodeFor: aModel ifAbsent: [ nil ]
]

{ #category : 'accessing' }
LmResultTransition >> opacityOf: aPair at: t [
	"Answer how opaque the edge of aPair is at t (see opacityOfModel:at:)."

	aPair first ifNil: [ ^ t ].
	aPair second ifNil: [ ^ 1 - t ].
	^ 1
]

{ #category : 'accessing' }
LmResultTransition >> opacityOfModel: aModel at: t [
	"Answer how opaque the node of aModel is at t, from 0 to 1: 1 when both results hold it, t when it appears, 1 - t when it disappears."

	(self nodeOf: aModel in: to) ifNil: [ ^ 1 - t ].
	(self nodeOf: aModel in: from) ifNil: [ ^ t ].
	^ 1
]

{ #category : 'private' }
LmResultTransition >> originOf: aContainer at: t [

	^ aContainer isGraph
		  ifTrue: [ 0 @ 0 ]
		  ifFalse: [ (self absoluteBoundsOfModel: aContainer model at: t) origin ]
]

{ #category : 'private' }
LmResultTransition >> rectangle: aRectangle to: anotherRectangle at: t [

	^ (self between: aRectangle origin and: anotherRectangle origin at: t) corner:
		  (self between: aRectangle corner and: anotherRectangle corner at: t)
]

{ #category : 'private' }
LmResultTransition >> resample: aSequenceOfPoints to: anInteger [
	"Answer anInteger points spread evenly along the polyline aSequenceOfPoints, from its first point to its last; aSequenceOfPoints itself when it has that many."

	| lengths total |
	aSequenceOfPoints size = anInteger ifTrue: [ ^ aSequenceOfPoints ].
	aSequenceOfPoints size = 1 ifTrue: [ ^ Array new: anInteger withAll: aSequenceOfPoints first ].
	lengths := (1 to: aSequenceOfPoints size - 1) collect: [ :index |
		           (aSequenceOfPoints at: index) distanceTo: (aSequenceOfPoints at: index + 1) ].
	total := lengths sum.
	total = 0 ifTrue: [ ^ Array new: anInteger withAll: aSequenceOfPoints first ].
	^ (0 to: anInteger - 1) collect: [ :step |
		  | wanted segment |
		  wanted := total * step / (anInteger - 1).
		  segment := 1.
		  [ segment < lengths size and: [ wanted > (lengths at: segment) ] ] whileTrue: [
			  wanted := wanted - (lengths at: segment).
			  segment := segment + 1 ].
		  (lengths at: segment) = 0
			  ifTrue: [ aSequenceOfPoints at: segment ]
			  ifFalse: [
				  self
					  between: (aSequenceOfPoints at: segment)
					  and: (aSequenceOfPoints at: segment + 1)
					  at: (wanted / (lengths at: segment) min: 1) ] ]
]

{ #category : 'initialization' }
LmResultTransition >> setFrom: aResult to: anotherResult [

	from := aResult.
	to := anotherResult
]

{ #category : 'accessing' }
LmResultTransition >> to [
	"Answer the result I end at (t = 1)."

	^ to
]
