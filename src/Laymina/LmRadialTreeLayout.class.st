"
I lay out the edges of a level as a tree drawn around a center: the root is at the center, and each level of the tree is a ring around it. With `alignLeaves`, every leaf is on the outer ring (a radial dendrogram). See `LmLayout` for what all layouts share.

```
              x   y
               \ /             the root at the center,
          b --  a  -- c        depth 1 on the first ring,
               [r]             depth 2 on the second,
                 \             and so on; with alignLeaves
                  d -- z       every leaf on the outer ring
```

## Examples

```
LmRadialTreeLayout exampleCollectionHierarchy.
LmRadialTreeLayout exampleNotATree.
LmRadialTreeLayout exampleAlignedLeaves.
LmRadialTreeLayout exampleDeepestParents.
LmRadialTreeLayout exampleSortedChildren
```

`LmBlocGraphBuilder exampleRadialTree`, `LmBlocGraphBuilder exampleRadialTreeLarge` and `LmBlocGraphBuilder exampleRadialTreeAlignedLeavesLarge` (package `Laymina-Bloc`) show the drawings.

## Design Rationale

- **Any graph is accepted.** I use the spanning forest built by `LmForestLayout>>forestOf:` (see `LmSpanningForest`); the other edges do not move nodes and are routed. A single root is at the center; several roots share the first ring and the center stays empty.
- **Angles follow the room nodes need.** Along a ring, neighbors are separated along the tangent: a wide node needs its width at the top and bottom of the ring, where it lies beside its neighbors, but only its height on the sides, where they are stacked. Giving every leaf the same angle would size the whole ring for the worst place.
- **Exact separation.** Two neighbors on a ring are kept apart along their chord, and two rings are kept apart radially, using the extents of the rectangles projected on those directions, so nodes never overlap.
- **Short edges.** A ring pushed far out by many nodes pulls the rings inside it outward, so that the many edges to its nodes stay short.
- **Deterministic.** Leaves follow the order of the walk, which follows the order of the nodes and edges in the graph, or the order of `childrenSortBlock:` (see `LmForestLayout`).
- **Limits.** Rings are full circles: an unbalanced tree leaves empty sectors. Angles depend on leaf counts and sizes only, not on the depth of subtrees.

## Usage

1. Users create me (`LmRadialTreeLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters, described by `parameters`:
	- `levelGap` (40): space between two rings, from the farthest corner of the inner ring to the nearest side of the outer one.
	- `nodeGap` (10): smallest space between two neighbors of a ring.
	- `startAngle` (-90): angle in degrees of the first leaf, clockwise from the right; -90 is the top.
	- `alignLeaves` (false): put every leaf on the outer ring.
	- `parents` (`#first`) and `childrenSortBlock:`, inherited from `LmForestLayout`: which predecessor a node hangs under and the order of roots and siblings.
3. I keep no state between two calls of `place:`; the center of the rings is the origin of my placement.

## Implementation Notes

1. **Forest and rings** (`ringsOf:`): the ring of a node is its depth in the forest, plus one when several roots share the first ring; with `alignLeaves`, leaves take the last ring.
2. **Leaf angles** (`leafAnglesOf:`): leaves are taken in walk order from `startAngle`. A leaf needs, along the ring, twice its half extent projected on the tangent at its angle (`half:along:`) plus `nodeGap`. Since that need depends on the angle, three passes start from equal angles and give each step between two leaves the mean of their needs, scaled to the full circle.
3. **Parent angles** (`anglesOf:`): bottom-up, a parent takes the mean angle of its first and last child.
4. **Radii, outward** (`radiiOf:rings:angles:`): a ring starts `levelGap` beyond the farthest corner of the previous ring (`excessOf:in:radius:angles:`) plus the largest half extent of its own nodes along their radius (`innerReachOf:in:angles:`): every point of a rectangle is at least its center radius minus that projection from the center. A ring then grows until each pair of neighbors fits (`crowdedRadiusOf:in:angles:`): their chord, 2 r sin(a / 2) for an angle a, runs along the tangent at their mid-angle and must hold their half extents along it plus `nodeGap`.
5. **Radii, inward**: from the outer ring in, a ring moves outward to the smallest distance its outer neighbor allows. Moving out never brings rings closer, and the corner reach is taken at the former, smaller radius, which bounds it at the larger one.
6. **Placement** (`place:`): each center is at the radius of its ring, on its angle.

Costs: linear in the number of nodes for the forest and angles, plus sorting each ring by angle; the corner reach evaluates four corners per node.

## Invariants and Assumptions

- No two nodes overlap; neighbors on a ring are at least `nodeGap` apart along their chord, and rings at least `levelGap` apart.
- Every node of a ring is at the same distance from the center.
"
Class {
	#name : 'LmRadialTreeLayout',
	#superclass : 'LmForestLayout',
	#instVars : [
		'levelGap',
		'nodeGap',
		'startAngle',
		'alignLeaves'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmRadialTreeLayout class >> description [

	^ 'Draws the edges as a tree whose root is at the center and whose levels are rings around it. Leaves go around the circle in the order of a depth-first walk, each with a share of the circle proportional to the room it needs where it lies; a parent takes the mean angle of its first and last child. Rings grow until neighbors do not overlap, and inner rings move out next to crowded outer ones. With aligned leaves, every leaf is on the outer ring. A graph that is not a tree is cut into a spanning forest; several roots share the first ring.'
]

{ #category : 'examples' }
LmRadialTreeLayout class >> exampleAlignedLeaves [
	"Inspect the same graph with every leaf on the outer ring."

	<example>
	| graph |
	graph := self notATreeSample graph.
	graph layout: self instanceAlignedLeaves.
	^ graph computeLayout inspect
]

{ #category : 'examples' }
LmRadialTreeLayout class >> exampleNotATree [
	"Inspect the radial layout of a graph that is not a tree: two roots share the first ring, #d stays under #b, its first parent, and the edges closing a cycle or a loop do not move nodes."

	<example>
	| graph |
	graph := self notATreeSample graph.
	graph layout: self instanceDefault.
	^ graph computeLayout inspect
]

{ #category : 'instances' }
LmRadialTreeLayout class >> instanceAlignedLeaves [
	"A radial tree layout putting every leaf on the outer ring: a radial dendrogram."

	<sampleInstance>
	^ self new
		  alignLeaves: true;
		  yourself
]

{ #category : 'describing' }
LmRadialTreeLayout class >> layoutName [

	^ 'Radial tree'
]

{ #category : 'describing' }
LmRadialTreeLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder number: #levelGap)
		label: 'Level gap';
		default: 40;
		minimum: 0;
		help: 'Space between two rings, measured between the nodes of both rings.'.
	(aBuilder number: #nodeGap)
		label: 'Node gap';
		default: 10;
		minimum: 0;
		help: 'Smallest space between two neighbors of a ring; a ring grows when its nodes need more room.'.
	(aBuilder number: #startAngle)
		label: 'Start angle';
		default: -90;
		help: 'Angle in degrees of the first leaf; -90 puts it at the top, the next ones follow clockwise.'.
	(aBuilder boolean: #alignLeaves)
		label: 'Align leaves';
		default: false;
		help: 'Put every leaf on the outer ring (a radial dendrogram) instead of one ring below its parent.'
]

{ #category : 'samples' }
LmRadialTreeLayout class >> sampleAlignedLeaves [

	<layoutSample>
	^ self newSample
		  name: 'Large tree, leaves aligned';
		  description: 'The sixty classes of the large tree with all leaves on the outer ring.';
		  edges: self largeHierarchyEdges;
		  parameters: { (#alignLeaves -> true) };
		  yourself
]

{ #category : 'accessing' }
LmRadialTreeLayout >> alignLeaves [

	^ alignLeaves
]

{ #category : 'accessing' }
LmRadialTreeLayout >> alignLeaves: aBoolean [

	alignLeaves := aBoolean
]

{ #category : 'private' }
LmRadialTreeLayout >> anglesFor: aCollection in: aLevel at: anAngleArray [
	"Answer new angles for the leaves of aCollection, now at anAngleArray: each step between two neighbors is the mean of their needs along the tangent at their current angles, and the steps are scaled to the full circle from the start angle."

	| needs steps total angle |
	needs := aCollection
		         with: anAngleArray
		         collect: [ :each :leafAngle | (self half: (aLevel extentOf: each) along: leafAngle + Float halfPi) * 2 + nodeGap ].
	steps := (1 to: aCollection size) collect: [ :index | (needs at: index) + (needs atWrap: index + 1) / 2 ].
	total := steps inject: 0 into: [ :sum :each | sum + each ].
	angle := startAngle degreesToRadians.
	^ steps collect: [ :each |
		  | current |
		  current := angle.
		  angle := angle + (each * Float twoPi / total).
		  current ]
]

{ #category : 'private' }
LmRadialTreeLayout >> anglesOf: aForest [
	"Answer the angle of each node, in radians from the right, clockwise. Leaves go around the circle in walk order from the start angle, each with a share of the circle proportional to the room it needs along the ring where it lies (see leafAnglesOf:). A parent takes the mean angle of its first and last child."

	| angles |
	angles := self leafAnglesOf: aForest.
	aForest order reverseDo: [ :each |
		(aForest isLeaf: each) ifFalse: [
			| children |
			children := aForest childrenOf: each.
			angles at: each put: (angles at: children first) + (angles at: children last) / 2 ] ].
	^ angles
]

{ #category : 'private' }
LmRadialTreeLayout >> crowdedRadiusOf: aCollection in: aLevel angles: anAngleDictionary [
	"Answer the smallest radius at which no two neighbors of aCollection, sorted by angle, come closer than nodeGap. The chord between two neighbors runs along the tangent at their mid-angle and spans the angle a in 2 r sin(a / 2); the rectangles stay apart when that chord is longer than their half extents along it plus nodeGap."

	| sorted radius |
	aCollection size < 2 ifTrue: [ ^ 0 ].
	sorted := aCollection asSortedCollection: [ :a :b | (anAngleDictionary at: a) <= (anAngleDictionary at: b) ].
	radius := 0.
	1 to: sorted size do: [ :index |
		| current next first second angle tangent spacing |
		current := sorted at: index.
		next := sorted atWrap: index + 1.
		first := anAngleDictionary at: current.
		second := anAngleDictionary at: next.
		angle := second - first.
		angle <= 0 ifTrue: [ angle := angle + Float twoPi ].
		tangent := first + (angle / 2) + Float halfPi.
		spacing := (self half: (aLevel extentOf: current) along: tangent) + (self half: (aLevel extentOf: next) along: tangent)
		           + nodeGap.
		radius := radius max: spacing / (2 * (angle / 2) sin) ].
	^ radius
]

{ #category : 'private' }
LmRadialTreeLayout >> excessOf: aNode in: aLevel radius: aNumber angles: anAngleDictionary [
	"Answer how much farther than aNumber from the center the farthest corner of aNode goes when its center is at radius aNumber on its angle. It shrinks as the radius grows, so the value at a smaller radius is a safe bound for a larger one."

	| angle center half |
	angle := anAngleDictionary at: aNode.
	center := angle cos @ angle sin * aNumber.
	half := (aLevel extentOf: aNode) / 2.
	^ ({
		   (half x @ half y).
		   (half x negated @ half y).
		   (half x @ half y negated).
		   (half x negated @ half y negated) } inject: 0 into: [ :max :each | max max: (center + each) r ]) - aNumber
]

{ #category : 'private' }
LmRadialTreeLayout >> half: anExtent along: anAngle [
	"Answer half the length a rectangle of anExtent covers along the direction of anAngle (in radians): projecting the rectangle on that direction."

	^ anExtent x * anAngle cos abs + (anExtent y * anAngle sin abs) / 2
]

{ #category : 'initialization' }
LmRadialTreeLayout >> initialize [

	super initialize.
	levelGap := 40.
	nodeGap := 10.
	startAngle := -90.
	alignLeaves := false
]

{ #category : 'private' }
LmRadialTreeLayout >> innerReachOf: aCollection in: aLevel angles: anAngleDictionary [
	"Answer how far the nodes of aCollection, on one ring, reach toward the center: every point of a node is at least its radius minus half its extent along its angle from the center."

	^ aCollection inject: 0 into: [ :max :each | max max: (self half: (aLevel extentOf: each) along: (anAngleDictionary at: each)) ]
]

{ #category : 'testing' }
LmRadialTreeLayout >> isRadial [

	^ true
]

{ #category : 'private' }
LmRadialTreeLayout >> leafAnglesOf: aForest [
	"Answer an IdentityDictionary with the angle of each leaf. A leaf needs, along the ring, its extent projected on the tangent at its angle plus nodeGap: a wide node needs its width where it lies side by side with its neighbors (top and bottom) and only its height where they are stacked (left and right). Since that room depends on the angle, three passes start from equal angles and give each step between two leaves the mean of their needs, scaled to the full circle."

	| leaves angles result |
	leaves := aForest order select: [ :each | aForest isLeaf: each ].
	angles := (1 to: leaves size) collect: [ :index | startAngle degreesToRadians + (index - 1 * Float twoPi / leaves size) ].
	leaves size > 1 ifTrue: [ 3 timesRepeat: [ angles := self anglesFor: leaves in: aForest level at: angles ] ].
	result := IdentityDictionary new.
	leaves with: angles do: [ :each :leafAngle | result at: each put: leafAngle ].
	^ result
]

{ #category : 'accessing' }
LmRadialTreeLayout >> levelGap [

	^ levelGap
]

{ #category : 'accessing' }
LmRadialTreeLayout >> levelGap: aNumber [

	levelGap := aNumber
]

{ #category : 'accessing' }
LmRadialTreeLayout >> nodeGap [

	^ nodeGap
]

{ #category : 'accessing' }
LmRadialTreeLayout >> nodeGap: aNumber [

	nodeGap := aNumber
]

{ #category : 'private' }
LmRadialTreeLayout >> outerReachOf: aCollection in: aLevel radius: aNumber angles: anAngleDictionary [

	^ aCollection inject: 0 into: [ :max :each |
		  max max: (self
			   excessOf: each
			   in: aLevel
			   radius: aNumber
			   angles: anAngleDictionary) ]
]

{ #category : 'placing' }
LmRadialTreeLayout >> place: aLevel [
	"Put the nodes of aLevel on rings around the origin: a node at the radius of its ring and at the angle of its leaves."

	| placement forest rings angles radii |
	placement := LmPlacement on: aLevel.
	aLevel isEmpty ifTrue: [ ^ placement ].
	forest := self forestOf: aLevel.
	rings := self ringsOf: forest.
	angles := self anglesOf: forest.
	radii := self radiiOf: aLevel rings: rings angles: angles.
	aLevel nodes do: [ :each |
		| angle |
		angle := angles at: each.
		placement centerAt: each put: angle cos @ angle sin * (radii at: (rings at: each) + 1) ].
	^ placement
]

{ #category : 'private' }
LmRadialTreeLayout >> radiiOf: aLevel rings: aRingDictionary angles: anAngleDictionary [
	"Answer the radius of each ring, from the center. Outward, each ring starts levelGap beyond the farthest corner of the previous ring and grows until its neighbors keep nodeGap between them. Then inward, a ring left far inside a crowded ring moves out next to it, which shortens the edges between them."

	| count members inner radii |
	count := (aRingDictionary inject: 0 into: [ :max :each | max max: each ]) + 1.
	members := (1 to: count) collect: [ :each | OrderedCollection new ].
	aLevel nodes do: [ :each | (members at: (aRingDictionary at: each) + 1) add: each ].
	inner := members collect: [ :each | self innerReachOf: each in: aLevel angles: anAngleDictionary ].
	radii := Array new: count withAll: 0.
	2 to: count do: [ :index |
		| radius |
		radius := (radii at: index - 1) + (self
			           outerReachOf: (members at: index - 1)
			           in: aLevel
			           radius: (radii at: index - 1)
			           angles: anAngleDictionary) + levelGap + (inner at: index).
		radii at: index put: (radius max: (self crowdedRadiusOf: (members at: index) in: aLevel angles: anAngleDictionary)) ].
	count - 1 to: 2 by: -1 do: [ :index |
		radii at: index put: ((radii at: index) max: (radii at: index + 1) - (inner at: index + 1) - levelGap - (self
			  outerReachOf: (members at: index)
			  in: aLevel
			  radius: (radii at: index)
			  angles: anAngleDictionary)) ].
	^ radii
]

{ #category : 'private' }
LmRadialTreeLayout >> ringsOf: aForest [
	"Answer the ring of each node, 0 being the center: its depth, one more when several roots share the first ring, and the last ring for leaves when they are aligned."

	| shift last rings |
	shift := aForest roots size > 1
		         ifTrue: [ 1 ]
		         ifFalse: [ 0 ].
	last := aForest height - 1.
	rings := IdentityDictionary new.
	aForest order do: [ :each |
		| depth |
		depth := (alignLeaves and: [ aForest isLeaf: each ])
			         ifTrue: [ last ]
			         ifFalse: [ aForest depthOf: each ].
		rings at: each put: depth + shift ].
	^ rings
]

{ #category : 'accessing' }
LmRadialTreeLayout >> startAngle [

	^ startAngle
]

{ #category : 'accessing' }
LmRadialTreeLayout >> startAngle: aNumber [

	startAngle := aNumber
]
