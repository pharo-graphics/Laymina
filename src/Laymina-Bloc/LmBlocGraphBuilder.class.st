"
I show a Laymina graph with Bloc: I create an element per node and per edge, measure the leaf elements to size their nodes, lay the graph out and move the elements where the result says. Elements of children are nested in the element of their compound node, and each edge element lives in the element of the deepest container holding both ends, so it moves with it.

I fill my `LmGraph` from domain models (`nodes:`, `nodes:children:`, `edgesFrom:`, `edgesToAll:`); shapes are blocks (`nodeShape:`, `compoundShape:`, `edgeShape:`) with plain defaults. `on:` draws an existing graph instead, each leaf a labeled box of the extent of its node (the graphs of the samples of the layouts, `LmLayoutSample>>graph`).

## Examples

Each example is named after the layout it shows; the `…Large` ones run it on hundreds of nodes taken from the image.

```
LmBlocGraphBuilder exampleTree.
LmBlocGraphBuilder exampleTreeLeftRightLarge.
LmBlocGraphBuilder exampleClusterTree.
LmBlocGraphBuilder exampleClusterTreeLeftRightLarge.
LmBlocGraphBuilder exampleRadialTree.
LmBlocGraphBuilder exampleRadialTreeLarge.
LmBlocGraphBuilder exampleRadialTreeAlignedLeavesLarge.
LmBlocGraphBuilder exampleSugiyama.
LmBlocGraphBuilder exampleSugiyamaOrientations.
LmBlocGraphBuilder exampleSugiyamaBeforeAndAfter.
LmBlocGraphBuilder exampleSugiyamaLeftRightLarge.
LmBlocGraphBuilder exampleForce.
LmBlocGraphBuilder exampleForceLarge.
LmBlocGraphBuilder exampleCircle.
LmBlocGraphBuilder exampleNestedLayouts.
LmBlocGraphBuilder exampleNestedLayoutsLarge
```

## Design Rationale

- Layout happens once, when asked (`build`, `relayout`), and not during each Bloc layout pass: visualization layouts are expensive and should not move nodes when a window is resized. Elements are therefore placed in containers using `BlBasicLayout`.
- The Laymina graph stays free of Bloc: I am the only place where the two meet.
- Edges are elements with a `BlPolylineGeometry` whose vertices are relative to the element, positioned at the bounds of the route.
- **Arrowheads are children of their edge element**, so they move, hide and go away with it. Each is a triangle (`BlPolygonGeometry`) whose tip is the end of the route, the target side, pointing along `LmEdgeRoute>>endDirection`; its vertices are computed already turned, so no transformation is needed. It takes the paint of the border of its edge element, so a custom `edgeShape:` keeps a matching arrowhead. `arrowheads: false` leaves them out (undirected graphs); `arrowheadExtent:` sets their length and width (8 @ 6). Edge elements do not clip their children, since an arrowhead may stick out of the bounds of the route.
- **Hovering a leaf highlights it.** While the mouse is over a leaf element, every other leaf element and every edge element is dimmed (`dimmedOpacity`), except those of its neighbors and of its edges, so that its links stand out in a dense graph. The highlight works on opacity alone, so custom shapes need nothing for it. Compound elements are never dimmed, since dimming one would dim its children. `highlightsOnHover: false` leaves it out.
- **Hovering a leaf can float its label.** With `floatingLabels:` given an `LmFloatingLabels`, the label of the leaf under the mouse is shown in a bubble beside it, on top of the graph, where it covers no other leaf; useful when the node is too small to show it. None by default.

## Usage

1. A user creates me, adds models and edges, chooses layouts (`layout:`, or on nodes of `graph`) and shapes.
2. `build` answers the container element, to add to a space or another element.
3. After changing layouts or element contents, `relayout` measures and places everything again, and removes the elements of edges the result hides (`LmLayoutResult>>showsEdge:`); nothing is animated in v1.
4. `elementFor:`, `edgeElementFor:`, `arrowheadElementFor:` and `result` give access to what I built.
5. `highlight:` brings the node of a model and its neighbors forward, as hovering it does, and `removeHighlight` shows everything again.

## Implementation Notes

- Positions are applied by the next Bloc layout pass of the container (its space, or `forceLayout` in tests).
- `measure:` sends `forceLayout` to each detached leaf element: Bloc's `measure:` with an unspecified extent answers 0 @ 0 for an element sized with `extent:`.
- A highlight sets the opacity of the elements to 1 or to `dimmedOpacity`: an opacity a custom shape gave its element is lost at the first highlight.
- Leaving a leaf removes the highlight only when that leaf is the highlighted one, so that moving from a leaf to the next works whatever the order of the leave and enter events.
"
Class {
	#name : 'LmBlocGraphBuilder',
	#superclass : 'Object',
	#instVars : [
		'graph',
		'nodeShape',
		'compoundShape',
		'edgeShape',
		'nodeElements',
		'edgeElements',
		'container',
		'result',
		'arrowheadElements',
		'arrowheadExtent',
		'showsArrowheads',
		'highlightsOnHover',
		'highlightedNode',
		'edgeLabelBlock',
		'labelElements',
		'previousResult',
		'draggableNodes',
		'offsets',
		'transitionDuration',
		'ghostNodes',
		'ghostEdges',
		'fullGraph',
		'collapsedModels',
		'transitionAnimation',
		'floatingLabels',
		'floatingLabel',
		'floatingNode'
	],
	#category : 'Laymina-Bloc',
	#package : 'Laymina-Bloc'
}

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleAngledLine [
	"Line at 30 degrees: twelve numbers one after the other."

	<example>
	^ self open: self instanceAngledLine titled: 'Laymina: line at an angle'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleAutomatic [
	"Automatic layout: six small graphs of different shapes, each laid out with the layout chosen for its shape, named in its label."

	<example>
	^ self open: self instanceAutomatic titled: 'Laymina: automatic layout'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleBalloonTree [
	"Balloon tree layout: a small class hierarchy, the subclasses of each class on a ring around it."

	<example>
	^ self open: self instanceBalloonTree titled: 'Laymina: balloon tree'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleBalloonTreeLarge [
	"Balloon tree layout on a larger graph: every collection class of the image, each subtree in its own circle."

	<example>
	^ self open: self instanceBalloonTreeLarge titled: 'Laymina: balloon tree, large (collection classes)'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleCells [
	"Flow of cells: the classes of Laymina, six per row whatever their widths, centered in their row."

	<example>
	^ self open: self instanceCells titled: 'Laymina: cells'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleCenteredCircle [
	"Circle around a node: SequenceableCollection in the middle, the other classes around it."

	<example>
	^ self open: self instanceCenteredCircle titled: 'Laymina: circle around a node'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleCircle [
	"Circle layout: a ring of twelve numbers with two chords."

	<example>
	^ self open: self instanceCircle titled: 'Laymina: circle'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleCircleFewerCrossings [
	"Circle layout ordering its nodes to cross fewer edges: the classes of Monticello that reference each other, neighbors next to each other."

	<example>
	^ self open: self instanceCircleFewerCrossings titled: 'Laymina: circle with fewer crossings'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleCirclePack [
	"Circle packing: the Collection hierarchy of the image, each class a circle holding its subclasses, a class without subclasses as large as its number of methods."

	<example>
	^ self open: self instanceCirclePack titled: 'Laymina: circle packing'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleClusterTree [
	"Cluster tree layout (dendrogram): a small class hierarchy, every leaf on the last level."

	<example>
	^ self open: self instanceClusterTree titled: 'Laymina: cluster tree'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleClusterTreeLeftRightLarge [
	"Cluster tree layout (dendrogram) growing to the right on a larger graph: every collection class of the image."

	<example>
	^ self open: self instanceClusterTreeLeftRightLarge titled: 'Laymina: cluster tree left to right, large (collection classes)'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleColumns [
	"Flow of columns: the classes of Laymina, from top to bottom, a new column before one gets higher than 600."

	<example>
	^ self open: self instanceColumns titled: 'Laymina: columns'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleComponents [
	"Components layout: the class hierarchies of the Laymina package, each as a tree, placed in a flow."

	<example>
	^ self open: self instanceComponents titled: 'Laymina: components'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleComponentsLarge [
	"Components layout on hundreds of nodes: the class hierarchies of the Bloc package, drawn as dots, each as a tree, placed in a flow."

	<example>
	^ self open: self instanceComponentsLarge titled: 'Laymina: components, large (Bloc class hierarchies)'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleConcentric [
	"Concentric rings: the most connected classes in the middle, those with fewer neighbors on outer rings."

	<example>
	^ self open: self instanceConcentric titled: 'Laymina: concentric'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleConditional [
	"Conditional layout: the class hierarchies of Laymina as a tree, the classes alone in a grid beside it."

	<example>
	^ self open: self instanceConditional titled: 'Laymina: conditional'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleFocus [
	"Around a focus: the first class in the middle, the others on the ring of their distance from it."

	<example>
	^ self open: self instanceFocus titled: 'Laymina: around a focus'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleFocusBeforeAndAfter [
	"The large class tree around its first class twice, with the measures of each drawing: on the left each ring in breadth-first order, on the right after angle relaxation (LmFocusLayout>>sweeps:), where children face their parents and edges no longer cross."

	<example>
	^ self
		  openPanelsSideBySide: {
			  (self panelOf: self instanceFocusUnrelaxed titled: 'Before: rings in breadth-first order (sweeps 0)' extent: 820 @ 860).
			  (self panelOf: self instanceFocus titled: 'After: angles relaxed (sweeps 4, the default)' extent: 820 @ 860) }
		  titled: 'Laymina: focus layout before and after angle relaxation'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleForce [
	"Force layout: a ring of twelve numbers with two chords."

	<example>
	^ self open: self instanceForce titled: 'Laymina: force'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleForceFromCircle [
	"Force layout refining a circle: the ring of twelve numbers starts on a circle and its two chords pull it a little."

	<example>
	^ self open: self instanceForceFromCircle titled: 'Laymina: force from a circle'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleForceLarge [
	"Force layout on hundreds of nodes: the Bloc classes that reference each other, drawn as dots."

	<example>
	^ self open: self instanceForceLarge titled: 'Laymina: force, large (Bloc class references)'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleHalfCircle [
	"Circle layout on a half circle: a ring of twelve numbers with two chords."

	<example>
	^ self open: self instanceHalfCircle titled: 'Laymina: half circle'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleIndentedTree [
	"Indented tree: one class per row, each subclass one indent right of its superclass."

	<example>
	^ self open: self instanceIndentedTree titled: 'Laymina: indented tree'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleMindMap [
	"Mind map: the root class in the middle, its subclasses split between its right and its left, each side a tidy tree."

	<example>
	^ self open: self instanceMindMap titled: 'Laymina: mind map'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleNestedLayouts [
	"Nested layouts: package boxes holding their classes, each box with its own layout (Sugiyama, vertical line)."

	<example>
	^ self open: self instanceNestedLayouts titled: 'Laymina: nested layouts'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleNestedLayoutsLarge [
	"Nested layouts on a larger graph: a flow of boxes, one per Laymina package tag, each laid out in layers (Sugiyama), with the references between classes."

	<example>
	^ self open: self instanceNestedLayoutsLarge titled: 'Laymina: nested layouts, large (Laymina classes by tag)'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleNonLayeredTree [
	"Non-layered tree layout: each class right below its superclass, boxes as high as their number of methods."

	<example>
	^ self open: self instanceNonLayeredTree titled: 'Laymina: non-layered tree'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleNonLayeredTreeLeftRightLarge [
	"Non-layered tree layout growing to the right on every collection class of the image; compare with exampleTreeLeftRightLarge, where every level is as wide as its widest box."

	<example>
	^ self
		  open: self instanceNonLayeredTreeLeftRightLarge
		  titled: 'Laymina: non-layered tree left to right, large (collection classes)'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleOval [
	"Oval layout: a ring of twelve numbers on an oval twice as wide as tall."

	<example>
	^ self open: self instanceOval titled: 'Laymina: oval'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> examplePartition [
	"Partition (icicle) layout: the Collection hierarchy, depth going right, each class as tall as its number of methods and those of its subclasses."

	<example>
	^ self open: self instancePartition titled: 'Laymina: partition (icicle)'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleRadialTree [
	"Radial tree layout: a small class hierarchy, its root at the center."

	<example>
	^ self open: self instanceRadialTree titled: 'Laymina: radial tree'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleRadialTreeAlignedLeavesLarge [
	"Radial tree layout with every leaf on the outer ring (radial dendrogram), on every collection class of the image."

	<example>
	^ self open: self instanceRadialTreeAlignedLeavesLarge titled: 'Laymina: radial tree, aligned leaves, large (collection classes)'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleRadialTreeLarge [
	"Radial tree layout on a larger graph: every collection class of the image."

	<example>
	^ self open: self instanceRadialTreeLarge titled: 'Laymina: radial tree, large (collection classes)'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleRectangleForce [
	"Force layout in a rectangle: the classes of Bloc that reference each other, kept in an 800 by 400 band."

	<example>
	^ self open: self instanceRectangleForce titled: 'Laymina: force in a rectangle'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleRectanglePack [
	"Rectangle packing: the classes of Laymina, packed tightly."

	<example>
	^ self open: self instanceRectanglePack titled: 'Laymina: rectangle packing'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleRotatedFlow [
	"Rotated flow: the classes of Laymina in a square flow whose rows rise by 30 degrees; the boxes stay upright."

	<example>
	^ self open: self instanceRotatedFlow titled: 'Laymina: rotated flow'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleSnake [
	"A chain of fourteen steps as a snake: every edge joins two neighbors, even where the rows turn."

	<example>
	^ self open: self instanceSnake titled: 'Laymina: snake'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleStress [
	"Stress layout: the ring of twelve numbers with two chords, symmetric and without randomness in the result."

	<example>
	^ self open: self instanceStress titled: 'Laymina: stress (Kamada-Kawai)'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleStressGrid [
	"Stress layout of a grid graph: the grid comes back from its edges alone."

	<example>
	^ self open: self instanceStressGrid titled: 'Laymina: stress on a grid graph'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleStretchedCells [
	"Stretched cells: the classes of Laymina, six per row, each box stretched to the height of the highest box of its row."

	<example>
	^ self open: self instanceStretchedCells titled: 'Laymina: stretched cells'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleSugiyama [
	"Sugiyama (layered) layout: a small dependency graph; the edge closing the cycle points back up."

	<example>
	^ self open: self instanceSugiyama titled: 'Laymina: Sugiyama'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleSugiyamaBeforeAndAfter [
	"The classes of Monticello laid out in layers twice, with the measures of each drawing: above with the phases of the first version and no arrowheads, below with the default phases (network simplex layering, median crossing reduction, Brandes and Koepf coordinates) and arrowheads."

	<example>
	^ self
		  openPanels: {
			  (self
				   panelOf: self instanceSugiyamaMonticelloVersion1
				   titled: 'Before: short edges layering, barycenter ordering, mean-of-neighbors coordinates, no arrowheads'
				   extent: 1600 @ 460).
			  (self
				   panelOf: self instanceSugiyamaMonticello
				   titled: 'Now: network simplex layering, median + transpose ordering, Brandes-Koepf coordinates, arrowheads'
				   extent: 1600 @ 460) }
		  titled: 'Laymina: Sugiyama before and after (Monticello classes)'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleSugiyamaClustersOffAndOn [
	"The same package boxes laid out in layers twice: above as opaque boxes (each box alone, edges across boxes ignored), below as clusters (edges across boxes place the classes). Clusters may still overlap: contiguity comes with step 4 of E11."

	<example>
	^ self
		  openPanels: {
			  (self panelOf: (self instanceSugiyamaClusters: false) titled: 'Clusters off: boxes laid out alone' extent: 900 @ 420).
			  (self panelOf: (self instanceSugiyamaClusters: true) titled: 'Clusters on: one layered drawing' extent: 900 @ 420) }
		  titled: 'Laymina: Sugiyama clusters off and on'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleSugiyamaEdgeLabels [
	"Layered layout with edge labels, placed by the layout so that no node covers them."

	<example>
	^ self open: self instanceSugiyamaEdgeLabels titled: 'Laymina: layered, edge labels'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleSugiyamaLeftRightLarge [
	"Sugiyama (layered) layout from left to right on a larger graph: the dependencies between Bloc packages."

	<example>
	^ self open: self instanceSugiyamaLeftRightLarge titled: 'Laymina: Sugiyama left to right, large (Bloc packages)'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleSugiyamaOrientations [
	"Sugiyama (layered) layout in its four orientations, on the same graph."

	<example>
	^ self open: self instanceSugiyamaOrientations titled: 'Laymina: Sugiyama orientations'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleSugiyamaSplines [
	"Layered layout with curved edges: long edges are smooth curves through their bends."

	<example>
	^ self open: self instanceSugiyamaSplines titled: 'Laymina: layered, curved edges'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleSunburst [
	"Sunburst layout: the Collection hierarchy, Collection in the center, each class a sector as wide as its number of methods and those of its subclasses."

	<example>
	^ self open: self instanceSunburst titled: 'Laymina: sunburst'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleTree [
	"Tree layout: a small class hierarchy."

	<example>
	^ self open: self instanceTree titled: 'Laymina: tree'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleTreeDeepestParentsLarge [
	"Tree layout as a dominance tree: each Bloc package under the deepest package using it; compare with exampleSugiyamaLeftRightLarge, which draws every dependency."

	<example>
	^ self open: self instanceTreeDeepestParentsLarge titled: 'Laymina: tree with deepest parents, large (Bloc package dependencies)'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleTreeLeftRightLarge [
	"Tree layout growing to the right on a larger graph: every collection class of the image."

	<example>
	^ self open: self instanceTreeLeftRightLarge titled: 'Laymina: tree left to right, large (collection classes)'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleTreeMap [
	"Treemap layout: the package tags of Laymina holding their classes, sized by their number of methods."

	<example>
	^ self open: self instanceTreeMap titled: 'Laymina: treemap'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleTreeSortedChildren [
	"Tree layout with sorted siblings: the subclasses with the most methods come first."

	<example>
	^ self open: self instanceTreeSortedChildren titled: 'Laymina: tree with sorted children'
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceAngledLine [
	"A builder with a line at 30 degrees: the ring of twelve numbers of instanceForce."

	<sampleInstance>
	^ self instanceForce
		  layout: (LmAngledLineLayout new
			   angle: 30;
			   yourself);
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceAutomatic [
	"A builder with automatic layouts: six small graphs of different shapes (LmAutomaticLayout class>>sampleShapes), drawn as dots, each in a box labeled by its shape and the layout chosen for it."

	<sampleInstance>
	| builder automatic |
	builder := self on: LmAutomaticLayout sampleShapes graph.
	builder router: LmPolylineRouter new.
	automatic := LmAutomaticLayout new.
	builder nodeShape: [ :each |
		BlElement new
			extent: 12 @ 12;
			geometry: BlCircleGeometry new;
			background: Color blue;
			yourself ].
	builder compoundShape: [ :each |
		builder compoundElementLabeled: ('{1}: {2}' format: {
			 each.
			 (automatic choiceFor: (LmLevel childrenOf: (builder graph nodeFor: each))) }) ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceBalloonTree [
	"A builder with a balloon tree layout: the small class hierarchy of instanceTree, each subtree in a circle around its parent."

	<sampleInstance>
	^ self instanceTree
		  layout: LmBalloonTreeLayout new;
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceBalloonTreeLarge [
	"A builder with a balloon tree layout on every collection class of the image, drawn as dots so that the balloons show."

	<sampleInstance>
	^ self instanceTreeLeftRightLarge
		  layout: (LmBalloonTreeLayout new
			   nodeGap: 4;
			   yourself);
		  nodeShape: [ :each |
			  BlElement new
				  extent: 8 @ 8;
				  geometry: BlCircleGeometry new;
				  background: Color blue;
				  yourself ];
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceCells [
	"A builder with a flow of rows of six nodes each, centered in their row (Roassal's cell layout): the classes of Laymina, each drawn as a box as high as its number of methods."

	<sampleInstance>
	^ self instanceRectanglePack
		  layout: (LmFlowLayout new
			   nodesPerLine: 6;
			   alignment: #center;
			   yourself);
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceCenteredCircle [
	"A builder on ten Collection classes and their superclass edges, around SequenceableCollection, the first of the most connected."

	<sampleInstance>
	^ self on: LmCenteredCircleLayout smallTreeSample graph
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceCircle [
	"A builder with a circle layout: the ring of twelve numbers of instanceForce."

	<sampleInstance>
	^ self instanceForce
		  layout: LmCircleLayout new;
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceCircleFewerCrossings [
	"A builder with a circle whose nodes are ordered to cross fewer edges: classes of Monticello that reference each other (about 800 crossings in their own order, about 80 in this one)."

	<sampleInstance>
	^ self on: LmCircleLayout sampleMonticello graph
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceCirclePack [
	"A builder with a circle packing: the Collection hierarchy of the image, each class a circle around its subclasses, a class without subclasses as large as its number of methods, the largest circles packed first."

	<sampleInstance>
	| builder |
	builder := self new.
	builder layout: (LmCirclePackLayout new
		 weight: [ :aClass | aClass methods size max: 1 ];
		 weightScale: 3;
		 order: #largestFirst;
		 yourself).
	builder nodes: { Collection } children: [ :each | each subclasses asArray sorted: [ :a :b | a name <= b name ] ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceClusterTree [
	"A builder with a cluster tree layout (dendrogram): the small class hierarchy of instanceTree, every leaf on the last level."

	<sampleInstance>
	^ self instanceTree
		  layout: (LmClusterTreeLayout new
			   horizontalGap: 10;
			   verticalGap: 30;
			   yourself);
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceClusterTreeLeftRightLarge [
	"A builder with a cluster tree layout (dendrogram) growing to the right, on every collection class of the image."

	<sampleInstance>
	^ self instanceTreeLeftRightLarge
		  layout: (LmClusterTreeLayout new
			   orientation: #leftRight;
			   horizontalGap: 4;
			   verticalGap: 40;
			   yourself);
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceColumns [
	"A builder with a flow filling columns of at most 600 high, from top to bottom, then rightward (Roassal's horizontal flow): the classes of Laymina, each drawn as a box as high as its number of methods."

	<sampleInstance>
	^ self instanceRectanglePack
		  layout: (LmFlowLayout new
			   direction: #columns;
			   maximumLength: 600;
			   yourself);
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceComponents [
	"A builder with a components layout: the classes of the Laymina package and their superclass edges, each class hierarchy laid out as a tree, the hierarchies placed in a flow."

	<sampleInstance>
	| builder |
	builder := self new.
	builder layout: (LmComponentsLayout new
		 componentLayout: (LmTreeLayout new
			  horizontalGap: 10;
			  verticalGap: 30;
			  yourself);
		 arrangementLayout: (LmFlowLayout new
			  gap: 30;
			  maximumLength: 1200;
			  yourself);
		 yourself).
	builder nodes: ('Laymina' asPackage definedClasses asSortedCollection: [ :a :b | a name <= b name ]).
	builder edgesFrom: #superclass.
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceComponentsLarge [
	"A builder with a components layout on hundreds of nodes: the classes of the Bloc package having a superclass or a subclass in it, drawn as dots, each class hierarchy laid out as a tree, the hierarchies placed in a flow."

	<sampleInstance>
	| builder classes |
	builder := self new.
	builder layout: (LmComponentsLayout new
		 componentLayout: (LmTreeLayout new
			  horizontalGap: 4;
			  verticalGap: 20;
			  yourself);
		 arrangementLayout: (LmFlowLayout new
			  gap: 20;
			  maximumLength: 1400;
			  yourself);
		 yourself).
	builder nodeShape: [ :each |
		BlElement new
			extent: 8 @ 8;
			geometry: BlCircleGeometry new;
			background: Color blue;
			yourself ].
	classes := 'Bloc' asPackage definedClasses.
	builder nodes: ((classes select: [ :each |
		  (classes includes: each superclass) or: [ each subclasses anySatisfy: [ :subclass | classes includes: subclass ] ] ])
			 asSortedCollection: [ :a :b | a name <= b name ]).
	builder edgesFrom: #superclass.
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceConcentric [
	"A builder on the large tree laid out on concentric rings: the classes with the most neighbors in the middle, the others on rings around them."

	<sampleInstance>
	^ self on: LmConcentricLayout largeTreeSample graph
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceConditional [
	"A builder with a conditional layout: the classes of Laymina with their superclass edges, the classes in a hierarchy of Laymina laid out as a tree from left to right, the classes alone in a grid on its right."

	<sampleInstance>
	| builder classes |
	builder := self new.
	classes := 'Laymina' asPackage definedClasses asSortedCollection: [ :a :b | a name <= b name ].
	builder layout: (LmConditionalLayout new
		 condition: [ :each |
			 (classes includes: each superclass) or: [ each subclasses anySatisfy: [ :subclass | classes includes: subclass ] ] ];
		 thenLayout: (LmTreeLayout new
			  orientation: #leftRight;
			  horizontalGap: 6;
			  verticalGap: 40;
			  yourself);
		 elseLayout: (LmGridLayout new
			  columns: 3;
			  yourself);
		 arrangementLayout: (LmHorizontalLineLayout new
			  gap: 60;
			  alignment: #start;
			  yourself);
		 yourself).
	builder nodes: classes.
	builder edgesFrom: #superclass.
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceFocus [
	"A builder on the large tree laid out around its first class."

	<sampleInstance>
	^ self on: LmFocusLayout largeTreeSample graph
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceFocusUnrelaxed [
	"A builder on the large tree laid out around its first class, rings in breadth-first order (no angle relaxation)."

	<sampleInstance>
	| graph |
	graph := LmFocusLayout largeTreeSample graph.
	graph layout sweeps: 0.
	^ self on: graph
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceForce [
	"A builder with a force layout: a ring of twelve numbers with a few chords."

	<sampleInstance>
	| builder |
	builder := self new.
	builder layout: LmForceLayout new.
	builder nodes: (1 to: 12).
	1 to: 12 do: [ :each | builder graph addEdgeFromModel: each toModel: each \\ 12 + 1 ].
	#( #( 1 7 ) #( 3 9 ) ) do: [ :each | builder graph addEdgeFromModel: each first toModel: each last ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceForceFromCircle [
	"A builder with a force layout starting from a circle at a low temperature: the ring of twelve numbers of instanceForce, its two chords pulling the circle a little."

	<sampleInstance>
	^ self instanceForce
		  layout: LmForceLayout instanceFromCircle;
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceForceLarge [
	"A builder with a force layout on hundreds of nodes, drawn as dots: the large sample graph, a tree with more edges between nodes chosen at random."

	<sampleInstance>
	| builder |
	builder := self on: LmForceLayout sampleLargeGraph graph.
	builder nodeShape: [ :each |
		BlElement new
			extent: 8 @ 8;
			geometry: BlCircleGeometry new;
			background: (each \\ 7 = 0
				 ifTrue: [ Color orange ]
				 ifFalse: [ Color blue ]);
			yourself ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceHalfCircle [
	"A builder with a half circle layout: the ring of twelve numbers of instanceForce."

	<sampleInstance>
	^ self instanceForce
		  layout: LmCircleLayout instanceHalfCircle;
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceIndentedTree [
	"A builder on the large tree laid out as an indented tree: a class hierarchy as a file explorer shows folders."

	<sampleInstance>
	^ self on: LmIndentedTreeLayout largeTreeSample graph
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceMindMap [
	"A builder on the large tree laid out as a mind map: the root in the middle, its subtrees on both sides."

	<sampleInstance>
	^ self on: LmMindMapLayout largeTreeSample graph
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceNestedLayouts [
	"A builder with nested layouts: two package boxes in a horizontal line, the first one laid out in layers (Sugiyama), the second as a vertical line, with an edge across boxes."

	<sampleInstance>
	| builder |
	builder := self new.
	builder layout: (LmHorizontalLineLayout new
		 gap: 30;
		 alignment: #start;
		 yourself).
	builder router: LmPolylineRouter new.
	builder nodes: #( 'Graph' 'Bloc' ) children: [ :each |
		each = 'Graph'
			ifTrue: [ #( #LmGraph #LmNode #LmEdge #LmLevel ) ]
			ifFalse: [
				each = 'Bloc'
					ifTrue: [ #( #LmBlocGraphBuilder #BlElement ) ]
					ifFalse: [ #(  ) ] ] ].
	(builder graph nodeFor: 'Graph') layout: (LmSugiyamaLayout new
		 layerGap: 25;
		 nodeGap: 10;
		 yourself).
	(builder graph nodeFor: 'Bloc') layout: LmVerticalLineLayout new.
	#( 'Graph' 'Bloc' ) do: [ :each | (builder graph nodeFor: each) padding: 20 ].
	#( #( #LmGraph #LmNode ) #( #LmGraph #LmEdge ) #( #LmNode #LmLevel ) #( #LmEdge #LmLevel ) #( #LmGraph #LmLevel )
	   #( #LmBlocGraphBuilder #LmGraph ) ) do: [ :each | builder graph addEdgeFromModel: each first toModel: each last ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceNestedLayoutsLarge [
	"A builder with nested layouts: a flow of boxes, collections, numbers and streams, each labeled by its name and laid out in layers (Sugiyama), each class linked to its subclasses."

	<sampleInstance>
	| builder |
	builder := self on: (LmSugiyamaLayout nestedSample
		            layoutClass: LmFlowLayout;
		            parameters: {
			            (#gap -> 30).
			            (#maximumLength -> 1400) };
		            graphParameters: { (#router -> LmPolylineRouter new) };
		            graph).
	builder compoundShape: [ :each | builder compoundElementLabeled: each asString ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceNonLayeredTree [
	"A builder with a non-layered tree layout: the ten collection classes of instanceTree, each box as high as its number of methods."

	<sampleInstance>
	| builder |
	builder := self instanceTree.
	builder layout: (LmNonLayeredTreeLayout new
		 horizontalGap: 10;
		 verticalGap: 20;
		 yourself).
	builder nodeShape: [ :each |
		(builder nodeElementLabeled: each name) constraintsDo: [ :c | c vertical exact: (each numberOfMethods max: 24) ] ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceNonLayeredTreeLeftRightLarge [
	"A builder with a non-layered tree layout growing to the right, on every collection class of the image, each box as wide as its name plus its number of methods."

	<sampleInstance>
	| builder |
	builder := self new.
	builder layout: (LmNonLayeredTreeLayout new
		 orientation: #leftRight;
		 horizontalGap: 4;
		 verticalGap: 30;
		 yourself).
	builder nodeShape: [ :each |
		(builder nodeElementLabeled: each name) constraintsDo: [ :c |
			c horizontal exact: each name size * 7 + 10 + each numberOfMethods ] ].
	builder nodes: (Collection withAllSubclasses asSortedCollection: [ :a :b | a name <= b name ]).
	builder edgesFrom: #superclass.
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceOval [
	"A builder with an oval layout twice as wide as tall: the ring of twelve numbers of instanceForce."

	<sampleInstance>
	^ self instanceForce
		  layout: LmOvalLayout new;
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instancePartition [
	"A builder with a partition (icicle) layout: the Collection hierarchy of the image, one band per depth, each class with a width proportional to its number of methods (subclasses included)."

	<sampleInstance>
	| builder |
	builder := self new.
	builder layout: (LmPartitionLayout new
		 extent: 1400 @ 700;
		 direction: #leftRight;
		 weight: [ :aClass | aClass methods size max: 1 ];
		 yourself).
	builder nodes: { Collection } children: [ :each | each subclasses asArray sorted: [ :a :b | a name <= b name ] ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceRadialTree [
	"A builder with a radial tree layout: the small class hierarchy of instanceTree, its root at the center."

	<sampleInstance>
	^ self instanceTree
		  layout: LmRadialTreeLayout new;
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceRadialTreeAlignedLeavesLarge [
	"A builder with a radial tree layout putting every leaf on the outer ring (a radial dendrogram), on every collection class of the image."

	<sampleInstance>
	^ self instanceTreeLeftRightLarge
		  layout: (LmRadialTreeLayout new
			   levelGap: 30;
			   nodeGap: 4;
			   alignLeaves: true;
			   yourself);
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceRadialTreeLarge [
	"A builder with a radial tree layout on every collection class of the image."

	<sampleInstance>
	^ self instanceTreeLeftRightLarge
		  layout: (LmRadialTreeLayout new
			   levelGap: 60;
			   nodeGap: 4;
			   yourself);
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceRectangleForce [
	"A builder with a force layout kept in an 800 by 400 band: the classes of the Bloc package that reference each other, as in instanceForceLarge."

	<sampleInstance>
	^ self instanceForceLarge
		  layout: LmRectangleForceLayout instanceWide;
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceRectanglePack [
	"A builder with a rectangle packing layout: the classes of Laymina, each drawn as a box as high as its number of methods, packed tightly."

	<sampleInstance>
	| builder |
	builder := self new.
	builder layout: (LmRectanglePackLayout new
		 gap: 4;
		 yourself).
	builder nodeShape: [ :aClass |
		(builder nodeElementLabeled: aClass name)
			constraintsDo: [ :c | c vertical exact: 20 + (aClass methods size * 2) ];
			yourself ].
	builder nodes: ('Laymina' asPackage definedClasses asArray sorted: [ :a :b | a name <= b name ]).
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceRotatedFlow [
	"A builder with a square flow rising by 30 degrees: the classes of Laymina, each drawn as a box as high as its number of methods."

	<sampleInstance>
	^ self instanceRectanglePack
		  layout: LmRotatedLayout instanceTiltedFlow;
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceSnake [
	"A builder on a chain of fourteen steps, each joined to the next, laid out as a snake: rows of five, every second row from right to left, so that every edge stays short."

	<sampleInstance>
	| graph |
	graph := LmGraph new.
	graph nodes: (1 to: 14) extent: [ :each | 60 @ 30 ].
	1 to: 13 do: [ :each | graph addEdgeFromModel: each toModel: each + 1 ].
	graph layout: LmFlowLayout instanceSnake.
	^ self on: graph
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceStress [
	"A builder with a stress layout: the ring of twelve numbers of instanceForce, drawn as a regular ring bent by its two chords."

	<sampleInstance>
	^ self instanceForce
		  layout: LmStressLayout new;
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceStressGrid [
	"A builder with a stress layout on a grid graph of six by six numbers, each joined to its right and lower neighbors: the layout finds the grid back from the edges alone."

	<sampleInstance>
	| builder |
	builder := self new.
	builder layout: LmStressLayout new.
	builder nodes: (1 to: 36).
	1 to: 36 do: [ :each |
		each \\ 6 = 0 ifFalse: [ builder graph addEdgeFromModel: each toModel: each + 1 ].
		each <= 30 ifTrue: [ builder graph addEdgeFromModel: each toModel: each + 6 ] ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceStretchedCells [
	"A builder with a flow of rows of six nodes each, every node as high as its row: the classes of Laymina, each drawn as a box as high as its number of methods at least."

	<sampleInstance>
	^ self instanceRectanglePack
		  layout: (LmFlowLayout new
			   nodesPerLine: 6;
			   alignment: #stretch;
			   yourself);
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceSugiyama [
	"A builder with a Sugiyama (layered) layout: a small dependency graph with a cycle, edges bent by a polyline router."

	<sampleInstance>
	| builder |
	builder := self new.
	builder layout: LmSugiyamaLayout new.
	builder router: LmPolylineRouter new.
	builder nodes: #( #parse #check #compile #link #run #debug ).
	#( #( #parse #check ) #( #check #compile ) #( #parse #compile ) #( #compile #link ) #( #link #run ) #( #run #debug )
	   #( #debug #compile ) #( #check #run ) ) do: [ :each | builder graph addEdgeFromModel: each first toModel: each last ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceSugiyamaClusters [
	"Package boxes laid out as clusters of a layered graph layout."

	<sampleInstance>
	^ self instanceSugiyamaClusters: true
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceSugiyamaClusters: aBoolean [
	"Classes of Laymina in package boxes, edges from class to class across boxes, all laid out in layers; with aBoolean the boxes are clusters of the graph layout."

	| builder |
	builder := self new.
	builder layout: (LmSugiyamaLayout new
		 clusters: aBoolean;
		 layerGap: 30;
		 nodeGap: 15;
		 yourself).
	builder router: LmPolylineRouter new.
	builder nodes: #( #LmGraphBuilder 'Graph' 'Engine' 'Bloc' ) children: [ :each |
		each = 'Graph'
			ifTrue: [ #( #LmGraph #LmNode #LmEdge ) ]
			ifFalse: [
				each = 'Engine'
					ifTrue: [ #( #LmLayoutEngine #LmLevel #LmPlacement ) ]
					ifFalse: [
						each = 'Bloc'
							ifTrue: [ #( #LmBlocGraphBuilder #BlElement ) ]
							ifFalse: [ #(  ) ] ] ] ].
	#( 'Graph' 'Engine' 'Bloc' ) do: [ :each | (builder graph nodeFor: each) padding: 15 ].
	#( #( #LmGraphBuilder #LmGraph ) #( #LmGraph #LmNode ) #( #LmGraph #LmEdge ) #( #LmGraph #LmLayoutEngine )
	   #( #LmLayoutEngine #LmLevel ) #( #LmLevel #LmPlacement ) #( #LmBlocGraphBuilder #LmGraph ) #( #LmBlocGraphBuilder
	      #BlElement ) #( #LmPlacement #LmNode ) ) do: [ :each | builder graph addEdgeFromModel: each first toModel: each last ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceSugiyamaEdgeLabels [
	"The layered layout of a graph that is not a tree with a label on every edge: each label gets room in the middle of its edge."

	<sampleInstance>
	| builder |
	builder := self on: LmSugiyamaLayout sampleNotATree graph.
	builder edgeLabel: [ :edge | 'to ' , edge target model printString ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceSugiyamaLeftRightLarge [
	"A builder with a Sugiyama (layered) layout from left to right on the Bloc package dependencies, with an edge from each package to each package it uses."

	<sampleInstance>
	^ self on: (LmSugiyamaLayout packagesSample
		   parameters: {
			   (#orientation -> #leftRight).
			   (#layerGap -> 80).
			   (#nodeGap -> 8) };
		   graphParameters: { (#router -> LmPolylineRouter new) };
		   graph)
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceSugiyamaMonticello [
	"A builder with the default Sugiyama (layered) layout on classes of Monticello referencing each other: network simplex layering, median crossing reduction, Brandes and Koepf coordinates, edges through their bends, arrowheads."

	<sampleInstance>
	^ self on: LmSugiyamaLayout sampleMonticello graph
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceSugiyamaMonticelloVersion1 [
	"A builder on the same graph as instanceSugiyamaMonticello, with the Sugiyama phases of the first version and without arrowheads, as drawn before."

	<sampleInstance>
	| graph |
	graph := LmSugiyamaLayout sampleMonticello graph.
	graph layout: LmSugiyamaLayout instanceVersion1Phases.
	^ (self on: graph)
		  arrowheads: false;
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceSugiyamaOrientations [
	"A builder with a Sugiyama (layered) layout in each of its four orientations: four boxes in a grid, each holding the same small compiler pipeline."

	<sampleInstance>
	| builder orientations |
	builder := self new.
	orientations := #( #topDown #leftRight #bottomUp #rightLeft ).
	builder layout: (LmGridLayout new
		 columns: 2;
		 gap: 30;
		 yourself).
	builder router: LmPolylineRouter new.
	builder nodeShape: [ :each | builder nodeElementLabeled: each value ].
	builder compoundShape: [ :each | builder compoundElementLabeled: 'orientation: #' , each ].
	builder nodes: orientations children: [ :each |
		each isSymbol
			ifTrue: [ #( #parse #check #compile #link #run #debug ) collect: [ :stage | each -> stage ] ]
			ifFalse: [ #(  ) ] ].
	orientations do: [ :each | self lay: builder pipelineIn: each ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceSugiyamaSplines [
	"The layered layout of the Bloc package dependencies with its edges drawn as curves through their bends."

	<sampleInstance>
	| builder |
	builder := self on: LmSugiyamaLayout samplePackages graph.
	builder router: LmSplineRouter new.
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceSunburst [
	"A builder with a sunburst layout: the Collection hierarchy of the image, Collection in the center, each class a sector as wide as its number of methods (subclasses included)."

	<sampleInstance>
	| builder |
	builder := self new.
	builder layout: (LmSunburstLayout new
		 extent: 700 @ 700;
		 ringGap: 2;
		 weight: [ :aClass | aClass methods size max: 1 ];
		 yourself).
	builder nodes: { Collection } children: [ :each | each subclasses asArray sorted: [ :a :b | a name <= b name ] ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceTree [
	"A builder with a tree layout: ten collection classes and their superclass edges; it is not built yet."

	<sampleInstance>
	| builder |
	builder := self new.
	builder layout: (LmTreeLayout new
		 horizontalGap: 10;
		 verticalGap: 30;
		 yourself).
	builder nodes: {
		Collection.
		SequenceableCollection.
		HashedCollection.
		OrderedCollection.
		ArrayedCollection.
		Array.
		String.
		Set.
		Dictionary.
		IdentityDictionary }.
	builder edgesFrom: #superclass.
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceTreeDeepestParentsLarge [
	"A builder with a tree layout growing to the right where each node hangs under its deepest predecessor (a dominance tree), on the same graph as instanceSugiyamaLeftRightLarge: the Bloc packages, each one under the deepest package using it."

	<sampleInstance>
	^ self on: (LmTreeLayout packagesSample
		   parameters: {
			   (#orientation -> #leftRight).
			   (#parents -> #deepest).
			   (#horizontalGap -> 6).
			   (#verticalGap -> 60) };
		   graph)
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceTreeLeftRightLarge [
	"A builder with a tree layout growing to the right, on more than a hundred nodes: every collection class of the image and their superclass edges."

	<sampleInstance>
	| builder |
	builder := self new.
	builder layout: (LmTreeLayout new
		 orientation: #leftRight;
		 horizontalGap: 4;
		 verticalGap: 40;
		 yourself).
	builder nodes: (Collection withAllSubclasses asSortedCollection: [ :a :b | a name <= b name ]).
	builder edgesFrom: #superclass.
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceTreeMap [
	"A builder with a treemap layout: the package tags of Laymina holding their classes, each class with an area proportional to its number of methods."

	<sampleInstance>
	| builder package |
	builder := self new.
	package := 'Laymina' asPackage.
	builder layout: (LmTreeMapLayout new
		 extent: 900 @ 600;
		 weight: [ :aClass | aClass methods size max: 1 ];
		 yourself).
	builder nodes: (package tags collect: [ :each | each name asString ] as: Array) sorted children: [ :each |
		each isString
			ifTrue: [ (package tagNamed: each) classes asArray sorted: [ :a :b | a name <= b name ] ]
			ifFalse: [ #(  ) ] ].
	builder graph nodes do: [ :each | each isLeaf ifFalse: [ each padding: 18 ] ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceTreeSortedChildren [
	"A builder with a tree layout whose siblings are sorted by their number of methods, the largest first: the ten collection classes of instanceTree."

	<sampleInstance>
	| builder |
	builder := self instanceTree.
	builder layout: (LmTreeLayout new
		 horizontalGap: 10;
		 verticalGap: 30;
		 childrenSortBlock: [ :a :b | a numberOfMethods >= b numberOfMethods ];
		 yourself).
	^ builder
]

{ #category : 'private - demo' }
LmBlocGraphBuilder class >> lay: aBuilder pipelineIn: anOrientation [
	"Give the box of anOrientation in aBuilder a Sugiyama layout in that orientation, and the edges of a small compiler pipeline between its children (orientation -> stage models): a cycle, a long edge and two parallel edges."

	(aBuilder graph nodeFor: anOrientation)
		padding: 20;
		layout: (LmSugiyamaLayout new
			 orientation: anOrientation;
			 layerGap: 30;
			 nodeGap: 12;
			 yourself).
	#( #( #parse #check ) #( #check #compile ) #( #parse #compile ) #( #compile #link ) #( #link #run ) #( #link #run )
	   #( #run #debug ) #( #debug #compile ) ) do: [ :pair |
		aBuilder graph addEdgeFromModel: anOrientation -> pair first toModel: anOrientation -> pair last ]
]

{ #category : 'instance creation' }
LmBlocGraphBuilder class >> on: aGraph [
	"Answer a builder drawing aGraph as it is, with its layout: each leaf a box of the extent of its node showing its model, each compound node a box labeled by its model."

	^ self new setGraph: aGraph
]

{ #category : 'private - demo' }
LmBlocGraphBuilder class >> open: aBuilder titled: aString [
	"Build aBuilder on a white background with a margin and open it in a space titled aString. The space is at least 800 @ 600; a graph larger than 1400 @ 900 is scaled down to fit."

	| graphElement extent scale frame root space |
	graphElement := aBuilder build.
	extent := aBuilder result extent max: 1 @ 1.
	scale := (1400 / extent x min: 900 / extent y) min: 1.
	graphElement transformDo: [ :t |
		t origin: BlAffineTransformationTopLeftOrigin new.
		t scaleBy: scale ].
	frame := BlElement new
		         extent: extent * scale;
		         addChild: graphElement;
		         yourself.
	root := BlElement new
		        layout: BlFrameLayout new;
		        constraintsDo: [ :c |
			        c horizontal matchParent.
			        c vertical matchParent ];
		        padding: (BlInsets all: 40);
		        background: Color white;
		        addChild: frame;
		        yourself.
	space := BlSpace new.
	space title: aString.
	space extent: (frame extent + 80 max: 800 @ 600).
	space root addChild: root.
	^ space show
]

{ #category : 'private - demo' }
LmBlocGraphBuilder class >> openPanels: aCollectionOfPanels titled: aString [
	"Open a space titled aString showing the panels one below the other, 10 apart."

	| root top space |
	root := BlElement new
		        background: Color veryVeryLightGray;
		        yourself.
	top := 0.
	aCollectionOfPanels do: [ :each |
		root addChild: (each
			 position: 0 @ top;
			 yourself).
		top := top + each extent y + 10 ].
	root extent: (aCollectionOfPanels inject: 0 into: [ :max :each | max max: each extent x ]) @ (top - 10).
	space := BlSpace new.
	space title: aString.
	space extent: root extent.
	space root addChild: root.
	^ space show
]

{ #category : 'private - demo' }
LmBlocGraphBuilder class >> openPanelsSideBySide: aCollectionOfPanels titled: aString [
	"Open a space titled aString showing the panels from left to right, 10 apart."

	| root left space |
	root := BlElement new
		        background: Color veryVeryLightGray;
		        yourself.
	left := 0.
	aCollectionOfPanels do: [ :each |
		root addChild: (each
			 position: left @ 0;
			 yourself).
		left := left + each extent x + 10 ].
	root extent: left - 10 @ (aCollectionOfPanels inject: 0 into: [ :max :each | max max: each extent y ]).
	space := BlSpace new.
	space title: aString.
	space extent: root extent.
	space root addChild: root.
	^ space show
]

{ #category : 'private - demo' }
LmBlocGraphBuilder class >> panelOf: aBuilder titled: aString extent: aPoint [
	"Build aBuilder and answer an element of extent aPoint showing aString, the measures of the drawing (LmLayoutMetrics>>summary) and the drawing below them, scaled down to fit, never enlarged."

	| graphElement panel |
	graphElement := aBuilder build.
	panel := BlElement new
		         extent: aPoint;
		         background: Color white;
		         yourself.
	panel addChild: (BlTextElement new
		 text: (aString asRopedText
			  fontSize: 15;
			  bold);
		 position: 12 @ 6;
		 yourself).
	panel addChild: (BlTextElement new
		 text: (aBuilder result metrics summary asRopedText
			  fontSize: 14;
			  foreground: Color darkGray);
		 position: 12 @ 28;
		 yourself).
	panel addChild: (BlScalableElement new
		 maxScale: 1;
		 contentElement: graphElement;
		 position: 10 @ 52;
		 extent: aPoint - (20 @ 60);
		 yourself).
	^ panel
]

{ #category : 'animating' }
LmBlocGraphBuilder >> addGhostsFor: aTransition [
	"Create, below my other elements, an element for each node and edge aTransition holds only in its first result, so that they fade out instead of vanishing; they are placed in the coordinates of the graph (showTransition:at:) and removed at the end (removeGhosts). A model the first graph no longer finds gets none; a leaf my node shape cannot draw (it reads my graph) is a box labeled with its model, of its former extent."

	self removeGhosts.
	aTransition models do: [ :model |
		(graph includesModel: model) ifFalse: [
			(aTransition from graph nodeFor: model ifAbsent: [ nil ]) ifNotNil: [ :old |
				ghostNodes at: model put: (old isLeaf
					 ifTrue: [
						 [ nodeShape value: model ]
							 on: LmInvalidGraphError
							 do: [ self nodeElementLabeled: model asString extent: old extent ] ]
					 ifFalse: [ compoundShape value: model ]) ] ] ].
	aTransition edgePairs do: [ :pair | pair second ifNil: [ ghostEdges at: pair put: (edgeShape value: pair first) ] ].
	ghostNodes values reverseDo: [ :each | container addChildFirst: each ].
	ghostEdges do: [ :each | container addChildFirst: each ]
]

{ #category : 'private' }
LmBlocGraphBuilder >> addHoverHandlersTo: aLeaf [
	"Let the element of aLeaf react to the mouse over it as chosen: highlight it (see highlightsOnHover:), float its label (see floatingLabels:)."

	highlightsOnHover ifTrue: [ self highlightOnHover: aLeaf ].
	floatingLabels ifNotNil: [ self floatLabelOnHover: aLeaf ]
]

{ #category : 'animating' }
LmBlocGraphBuilder >> animateFrom: aResult duration: aDuration [
	"Show my result at once as it was in aResult, then move my elements to my result over aDuration, slow at both ends (LmResultTransition from aResult to my result). Nodes and edges only in aResult get elements of their own for the time of the move, and fade out. A transition still running is stopped first (stopTransition)."

	| transition animation |
	self stopTransition.
	transition := LmResultTransition from: aResult to: result.
	self addGhostsFor: transition.
	self showTransition: transition at: 0.
	animation := BlNumberTransition new
		             from: 0;
		             to: 1;
		             duration: aDuration;
		             yourself.
	animation
		onStepDo: [ :t | transitionAnimation == animation ifTrue: [ self showTransition: transition at: (self ease: t) ] ];
		onFinishedDo: [
			transitionAnimation == animation ifTrue: [
					self showTransition: transition at: 1.
					self removeGhosts.
					transitionAnimation := nil ] ].
	transitionAnimation := animation.
	container addAnimation: animation
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> arrowheadElementFor: anEdge [

	^ arrowheadElements at: anEdge
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> arrowheadExtent: aPoint [
	"Set the length (x) and the width (y) of the arrowheads; 8 @ 6 by default."

	arrowheadExtent := aPoint
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> arrowheads: aBoolean [
	"Draw an arrowhead at the target end of each edge (the default), or not."

	showsArrowheads := aBoolean
]

{ #category : 'private' }
LmBlocGraphBuilder >> borderOf: aNode at: aRectangle toward: aPoint [
	"Answer where the half-line from the center of aRectangle, where aNode is drawn, toward aPoint leaves the shape of aNode: its circle when it is drawn as one (a circle packing), aRectangle otherwise."

	(result isCircle: aNode) ifFalse: [ ^ self borderOf: aRectangle toward: aPoint ].
	^ LmStraightRouter new clipCircle: aRectangle from: aRectangle floatCenter toward: aPoint
]

{ #category : 'dragging' }
LmBlocGraphBuilder >> borderOf: aRectangle toward: aPoint [
	"Answer where the segment from the center of aRectangle to aPoint leaves aRectangle, or its center when aPoint is inside."

	| center delta scale |
	center := aRectangle center.
	delta := aPoint - center.
	delta isZero ifTrue: [ ^ center ].
	scale := 1.
	delta x isZero ifFalse: [ scale := scale min: aRectangle width / 2 / delta x abs ].
	delta y isZero ifFalse: [ scale := scale min: aRectangle height / 2 / delta y abs ].
	^ center + (delta * scale)
]

{ #category : 'building' }
LmBlocGraphBuilder >> build [
	"Create the elements of the nodes and edges, lay them out and answer the element holding them (an LmGraphElement, which picks nodes through the spatial index of my result)."

	container := LmGraphElement new.
	container
		builder: self;
		layout: BlBasicLayout new;
		clipChildren: false.
	self createElementsIn: graph parentElement: container.
	graph edges do: [ :each | self createElementsOf: each ].
	self relayout.
	^ container
]

{ #category : 'collapsing' }
LmBlocGraphBuilder >> collapseOnDoubleClick: aNode [
	"Toggle aNode, a compound node or a collapsed one, on a double click on its element or on an element inside it."

	(nodeElements at: aNode) addEventHandlerOn: BlDoubleClickEvent do: [ :event |
		event consumed: true.
		self toggleCollapsed: aNode model ]
]

{ #category : 'collapsing' }
LmBlocGraphBuilder >> collapsedModels [
	"Answer the models of the compound nodes shown collapsed (empty when none, nil when I am not collapsible)."

	^ collapsedModels
]

{ #category : 'collapsing' }
LmBlocGraphBuilder >> collapsible: aBoolean [
	"When aBoolean is true, a double click on a compound node, or on a node inside it, collapses the innermost compound node (LmGraph>>collapsing:), and a double click on a collapsed node expands it; the graph is laid out again from the drawing on show, animated with a transition duration. Set it before build."

	collapsedModels := aBoolean
		                   ifTrue: [ Set new ]
		                   ifFalse: [ nil ]
]

{ #category : 'shapes' }
LmBlocGraphBuilder >> compoundElementLabeled: aString [
	"Answer the default compound element, a pale box sized by the layout, with aString in small gray letters in its top-left corner. The label lies in the padding of the node: give the node a padding of about 20 so that it does not overlap the children."

	^ BlElement new
		  background: (Color gray alpha: 0.08);
		  border: (BlBorder paint: (Color gray alpha: 0.6) width: 1);
		  addChild: (BlTextElement new
			   text: (aString asRopedText
				    fontSize: 9;
				    foreground: Color darkGray;
				    yourself);
			   position: 4 @ 3;
			   yourself);
		  yourself
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> compoundShape: aBlock [
	"aBlock answers the element of a model having children; I set its extent and add the elements of the children to it."

	compoundShape := aBlock
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> container [
	"Answer the element holding the whole graph."

	^ container
]

{ #category : 'private' }
LmBlocGraphBuilder >> createElementsIn: aContainer parentElement: anElement [

	aContainer children do: [ :each |
		| element |
		element := each isLeaf
			           ifTrue: [ nodeShape value: each model ]
			           ifFalse: [ compoundShape value: each model ].
		nodeElements at: each put: element.
		anElement addChild: element.
		draggableNodes ifTrue: [ self dragOnMove: each ].
		(collapsedModels isNotNil and: [ each isLeaf not or: [ collapsedModels includes: each model ] ]) ifTrue: [
			self collapseOnDoubleClick: each ].
		each isLeaf
			ifTrue: [ self addHoverHandlersTo: each ]
			ifFalse: [
				element
					layout: BlBasicLayout new;
					clipChildren: false.
				self createElementsIn: each parentElement: element ] ]
]

{ #category : 'private' }
LmBlocGraphBuilder >> createElementsOf: anEdge [
	"Create the element of anEdge, its arrowhead as a child of it, painted like its border, unless arrowheads are left out, and its label element when the edge label block gives it one."

	| element |
	element := edgeShape value: anEdge.
	element clipChildren: false.
	edgeElements at: anEdge put: element.
	showsArrowheads ifTrue: [
		arrowheadElements at: anEdge put: (BlElement new
			 background: element border paint;
			 yourself) ].
	edgeLabelBlock ifNotNil: [
		(edgeLabelBlock value: anEdge) ifNotNil: [ :text | labelElements at: anEdge put: (self defaultLabelElementFor: text asString) ] ]
]

{ #category : 'defaults' }
LmBlocGraphBuilder >> defaultCompoundElementFor: aModel [
	"Answer a pale box showing the print string of aModel."

	^ self compoundElementLabeled: aModel printString
]

{ #category : 'defaults' }
LmBlocGraphBuilder >> defaultEdgeElement [
	"Answer a thin gray line; its geometry comes from the route of its edge."

	^ BlElement new
		  background: BlTransparentBackground new;
		  border: (BlBorder paint: Color gray width: 1);
		  outskirts: BlOutskirts centered;
		  yourself
]

{ #category : 'private' }
LmBlocGraphBuilder >> defaultLabelElementFor: aString [
	"Answer the element of an edge label: the text on a white background, so that it stays readable over the edge."

	^ BlElement new
		  layout: BlFrameLayout new;
		  constraintsDo: [ :c |
			  c horizontal fitContent.
			  c vertical fitContent ];
		  padding: (BlInsets all: 2);
		  background: Color white;
		  addChild: (BlTextElement new text: aString asRopedText);
		  yourself
]

{ #category : 'defaults' }
LmBlocGraphBuilder >> defaultNodeElementFor: aModel [
	"Answer a light box showing the print string of aModel."

	^ self nodeElementLabeled: aModel printString
]

{ #category : 'private' }
LmBlocGraphBuilder >> dimAllBut: someNodes edges: someEdges [
	"Dim the leaf elements of the nodes not in someNodes and the elements of the edges not in someEdges, and show the others fully."

	graph nodes do: [ :each | each isLeaf ifTrue: [ (nodeElements at: each) opacity: (self opacityOf: each among: someNodes) ] ].
	graph edges do: [ :each | (edgeElements at: each) opacity: (self opacityOf: each among: someEdges) ]
]

{ #category : 'defaults' }
LmBlocGraphBuilder >> dimmedOpacity [
	"Answer the opacity of the elements a highlight puts in the background."

	^ 0.15
]

{ #category : 'dragging' }
LmBlocGraphBuilder >> dragOnMove: aNode [
	"Move the element of aNode with the pointer while a user drags it; the drag goes no further, so its parents do not pan."

	| element start |
	element := nodeElements at: aNode.
	element
		addEventHandlerOn: BlDragStartEvent do: [ :event |
			event consume.
			start := (element parent globalPointToLocal: event position) -> element position ];
		addEventHandlerOn: BlDragEvent do: [ :event |
			start ifNotNil: [
				event consume.
				self move: aNode to: start value + ((element parent globalPointToLocal: event position) - start key) ] ];
		addEventHandlerOn: BlDragEndEvent do: [ :event |
			event consume.
			start := nil ]
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> draggableNodes: aBoolean [
	"Let a user drag a node element alone, its edges following as straight lines (not by default: a drag then goes to the parent, which may pan). It applies to the elements built afterwards; laying out again puts the nodes back where the layout says."

	draggableNodes := aBoolean
]

{ #category : 'animating' }
LmBlocGraphBuilder >> ease: t [
	"Answer t eased in and out (smoothstep): slow at the start and the end of a transition."

	^ t * t * (3 - (2 * t))
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> edgeElementFor: anEdge [

	^ edgeElements at: anEdge
]

{ #category : 'private' }
LmBlocGraphBuilder >> edgeElementsOf: anEdge do: aBlock [
	"Evaluate aBlock with the element of anEdge, its label and its arrowhead, those it has."

	edgeElements at: anEdge ifPresent: aBlock.
	labelElements at: anEdge ifPresent: aBlock.
	arrowheadElements at: anEdge ifPresent: aBlock
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> edgeLabel: aBlock [
	"Label each edge with the string aBlock answers for it (an LmEdge), none when it answers nil. The label is measured and given to the edge (LmEdge>>labelExtent:), so a layered layout keeps room for it, and drawn at the middle of the route."

	edgeLabelBlock := aBlock
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> edgeShape: aBlock [
	"aBlock answers the element of an LmEdge; I give it a polyline geometry following the route of the edge."

	edgeShape := aBlock
]

{ #category : 'building' }
LmBlocGraphBuilder >> edgesFrom: aBlock [
	"See LmGraph>>edgesFrom:."

	graph edgesFrom: aBlock
]

{ #category : 'building' }
LmBlocGraphBuilder >> edgesToAll: aBlock [
	"See LmGraph>>edgesToAll:."

	graph edgesToAll: aBlock
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> elementFor: aModel [

	^ nodeElements at: (graph nodeFor: aModel)
]

{ #category : 'private' }
LmBlocGraphBuilder >> elementOriginOf: aNodeOrGraph [
	"Answer where the element of aNodeOrGraph starts, in the coordinates of my container: the corner of the square around its arc when the result draws it as a ring sector, the origin of its bounds otherwise; 0 @ 0 for the graph."

	(nodeElements includesKey: aNodeOrGraph) ifFalse: [ ^ 0 @ 0 ].
	^ (result arcOf: aNodeOrGraph)
		  ifNil: [ (result absoluteBoundsOf: aNodeOrGraph) origin ]
		  ifNotNil: [ :arc | arc center - arc outerRadius ]
]

{ #category : 'animating' }
LmBlocGraphBuilder >> finishTransition [
	"Stop the transition running, if any, and show my result as it is at the end of the transition."

	transitionAnimation ifNil: [ ^ self ].
	self stopTransition.
	self showTransition: (LmResultTransition from: result to: result) at: 1
]

{ #category : 'private' }
LmBlocGraphBuilder >> floatLabelOnHover: aNode [
	"Float the label of aNode while the mouse is over its element. As for the highlight, leaving another element does not remove it."

	(nodeElements at: aNode)
		addEventHandlerOn: BlMouseEnterEvent do: [ :event | self showFloatingLabelOf: aNode ];
		addEventHandlerOn: BlMouseLeaveEvent do: [ :event | floatingNode == aNode ifTrue: [ self removeFloatingLabel ] ]
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> floatingLabels: anLmFloatingLabels [
	"Float the label of a leaf beside it while the mouse is over its element, placed and shaped by anLmFloatingLabels; none when nil (the default). It applies to the elements built afterwards."

	floatingLabels := anLmFloatingLabels
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> graph [
	"Answer the Laymina graph I fill; use it to tune layouts, padding or the router."

	^ graph
]

{ #category : 'highlighting' }
LmBlocGraphBuilder >> highlight: aModel [
	"Bring the node of aModel forward: dim every leaf element but its own and those of its neighbors, and every edge element but those of its edges. Compound elements are never dimmed, since dimming one would dim its children too."

	self highlightNode: (graph nodeFor: aModel)
]

{ #category : 'private' }
LmBlocGraphBuilder >> highlightNode: aNode [

	| edges nodes |
	edges := (graph edges select: [ :each | each source == aNode or: [ each target == aNode ] ]) asIdentitySet.
	nodes := (edges collect: [ :each | each otherEnd: aNode ] as: IdentitySet)
		         add: aNode;
		         yourself.
	highlightedNode := aNode.
	self dimAllBut: nodes edges: edges
]

{ #category : 'private' }
LmBlocGraphBuilder >> highlightOnHover: aNode [
	"Highlight aNode while the mouse is over its element. Leaving another element does not remove the highlight, whatever the order in which the leave and enter events come."

	(nodeElements at: aNode)
		addEventHandlerOn: BlMouseEnterEvent do: [ :event | self highlightNode: aNode ];
		addEventHandlerOn: BlMouseLeaveEvent do: [ :event | highlightedNode == aNode ifTrue: [ self removeHighlight ] ]
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> highlightsOnHover: aBoolean [
	"Highlight a leaf while the mouse is over its element (the default), or not. It applies to the elements built afterwards."

	highlightsOnHover := aBoolean
]

{ #category : 'initialization' }
LmBlocGraphBuilder >> initialize [

	super initialize.
	graph := LmGraph new.
	nodeElements := IdentityDictionary new.
	edgeElements := IdentityDictionary new.
	arrowheadElements := IdentityDictionary new.
	labelElements := IdentityDictionary new.
	offsets := IdentityDictionary new.
	nodeShape := [ :model | self defaultNodeElementFor: model ].
	compoundShape := [ :model | self defaultCompoundElementFor: model ].
	edgeShape := [ :edge | self defaultEdgeElement ].
	showsArrowheads := true.
	arrowheadExtent := 8 @ 6.
	highlightsOnHover := true.
	draggableNodes := false
]

{ #category : 'dragging' }
LmBlocGraphBuilder >> is: aNode at: aMovedNode [
	"Answer whether aNode moves with aMovedNode: it is that node or a node below it."

	^ aNode includesAncestor: aMovedNode
]

{ #category : 'private' }
LmBlocGraphBuilder >> isLabelElement: anElement [
	"Answer whether anElement, a child of a node element, is part of the node's own shape (its label) rather than an element I placed in it: a node, an edge or an edge label."

	^ (nodeElements includes: anElement) not and: [
		  (edgeElements includes: anElement) not and: [ (labelElements includes: anElement) not ] ]
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> labelElementFor: anEdge [

	^ labelElements at: anEdge
]

{ #category : 'private' }
LmBlocGraphBuilder >> labelWidthOf: anElement [
	"Answer the width anElement, a label, takes: measured on a copy of its text for a text element (it may not be laid out yet), its extent otherwise."

	(anElement isKindOf: BlTextElement) ifFalse: [ ^ anElement extent x ].
	^ (BlTextElement new text: anElement text copy)
		  forceLayout;
		  width
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> layout: aLayout [
	"Use aLayout for the top-level nodes, and for the children of nodes without their own layout."

	graph layout: aLayout
]

{ #category : 'private' }
LmBlocGraphBuilder >> measure: anElement [
	"Answer the extent anElement takes on its own. Detached from any space (a first build), it is measured with forceLayout: Bloc's measure: with an unspecified extent answers 0 @ 0 for an element sized with extent:. In a space (laying out again a graph on show) the space has measured it already, and forceLayout is refused there."

	anElement isAttachedToSceneGraph ifFalse: [ anElement forceLayout ].
	^ anElement extent
]

{ #category : 'dragging' }
LmBlocGraphBuilder >> move: aNode to: aPoint [
	"Put the element of aNode at aPoint, in the coordinates of its parent, and draw the edges of aNode and of the nodes below it straight from border to border (a loop keeps its shape and moves along)."

	(nodeElements at: aNode) position: aPoint.
	offsets at: aNode put: aPoint - (result boundsOf: aNode) origin.
	graph edges do: [ :each |
		((result showsEdge: each) and: [ (self is: each source at: aNode) or: [ self is: each target at: aNode ] ]) ifTrue: [
			self place: (edgeElements at: each) along: (self movedRouteOf: each) ] ]
]

{ #category : 'dragging' }
LmBlocGraphBuilder >> movedBoundsOf: aNode [
	"Answer the bounds of aNode in the coordinates of the graph, after the moves of aNode and of its parents."

	| shift |
	shift := 0 @ 0.
	aNode ancestorsDo: [ :each | shift := shift + (offsets at: each ifAbsent: [ 0 @ 0 ]) ].
	^ (result absoluteBoundsOf: aNode) translateBy: shift
]

{ #category : 'dragging' }
LmBlocGraphBuilder >> movedRouteOf: anEdge [
	"Answer the route of anEdge after moves: a straight line from the border of its source to the border of its target (their circles, in a circle packing), in the coordinates of the container of its route; a loop is its route moved with its node."

	| route origin source target |
	route := result routeOf: anEdge.
	origin := route container isGraph
		          ifTrue: [ 0 @ 0 ]
		          ifFalse: [ (self movedBoundsOf: route container) origin ].
	source := self movedBoundsOf: anEdge source.
	anEdge source == anEdge target ifTrue: [
		| laidOutOrigin |
		laidOutOrigin := route container isGraph
			                 ifTrue: [ 0 @ 0 ]
			                 ifFalse: [ (result absoluteBoundsOf: route container) origin ].
		^ route translatedBy: source origin - origin - ((result absoluteBoundsOf: anEdge source) origin - laidOutOrigin) ].
	target := self movedBoundsOf: anEdge target.
	^ LmEdgeRoute
		  edge: anEdge
		  points: {
			  ((self borderOf: anEdge source at: source toward: target floatCenter) - origin).
			  ((self borderOf: anEdge target at: target toward: source floatCenter) - origin) }
		  container: route container
]

{ #category : 'private' }
LmBlocGraphBuilder >> newCircleLabelHolderIn: anElement [
	"Move the labels of anElement into a new holder as large as anElement, each centered at its top, and answer the holder."

	| holder |
	holder := BlElement new
		          id: #lmCircleLabels;
		          layout: BlFrameLayout new;
		          constraintsDo: [ :c |
			          c horizontal matchParent.
			          c vertical matchParent ];
		          preventMouseEvents;
		          yourself.
	anElement children asArray do: [ :each |
		(self isLabelElement: each) ifTrue: [
			each removeFromParent.
			each constraintsDo: [ :c |
				c frame horizontal alignCenter.
				c frame vertical alignTop ].
			holder addChild: each ] ].
	anElement addChildFirst: holder.
	^ holder
]

{ #category : 'picking' }
LmBlocGraphBuilder >> nodeAt: aPoint ifNone: aBlock [
	"Answer the innermost node whose element is at aPoint, in the coordinates of my container, or the value of aBlock. While the elements are where my result puts them, the spatial index of the result answers; once a node was dragged alone or during a transition, the node elements are searched instead."

	| found global |
	result ifNil: [ ^ aBlock value ].
	self showsResult ifTrue: [ ^ result nodeAt: aPoint ifNone: aBlock ].
	found := nil.
	global := container localPointToGlobal: aPoint.
	nodeElements keysAndValuesDo: [ :node :element |
		(element isVisible and: [ (0 @ 0 extent: element extent) containsPoint: (element globalPointToLocal: global) ]) ifTrue: [
			(found isNil or: [ self is: node at: found ]) ifTrue: [ found := node ] ] ].
	^ found ifNil: [ aBlock value ]
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> nodeElementFor: aNode [

	^ nodeElements at: aNode
]

{ #category : 'shapes' }
LmBlocGraphBuilder >> nodeElementLabeled: aString [
	"Answer the default leaf element, a light box, showing aString. Node shapes use me to show another label than the print string of their model."

	^ BlElement new
		  layout: BlFrameLayout new;
		  constraintsDo: [ :c |
			  c horizontal fitContent.
			  c vertical fitContent ];
		  padding: (BlInsets all: 4);
		  background: (Color r: 0.9 g: 0.93 b: 1.0);
		  border: (BlBorder paint: (Color r: 0.3 g: 0.4 b: 0.7) width: 1);
		  addChild: (BlTextElement new text: aString asRopedText);
		  yourself
]

{ #category : 'defaults' }
LmBlocGraphBuilder >> nodeElementLabeled: aString extent: aPoint [
	"Answer the default leaf element of extent aPoint showing aString, cut at its border when it does not fit."

	^ (self nodeElementLabeled: aString)
		  extent: aPoint;
		  clipChildren: true;
		  yourself
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> nodeShape: aBlock [
	"aBlock answers the element of a leaf model; it is measured to give the extent of its node."

	nodeShape := aBlock
]

{ #category : 'building' }
LmBlocGraphBuilder >> nodes: aCollection [
	"Add a top-level leaf node for each model of aCollection."

	aCollection do: [ :each | graph addNode: each extent: 0 @ 0 ]
]

{ #category : 'building' }
LmBlocGraphBuilder >> nodes: aCollection children: aBlock [
	"Add a top-level node for each model of aCollection, and below it the nodes of the models aBlock answers, recursively."

	graph nodes: aCollection extent: [ :each | 0 @ 0 ] children: aBlock
]

{ #category : 'private' }
LmBlocGraphBuilder >> opacityOf: anObject among: aCollection [

	^ (aCollection includes: anObject)
		  ifTrue: [ 1 ]
		  ifFalse: [ self dimmedOpacity ]
]

{ #category : 'private' }
LmBlocGraphBuilder >> place: aNode [
	"Move the element of aNode where the result puts it. A compound element takes the extent the layout computed; a leaf element too when a layout sized it (a treemap), otherwise it keeps its own. A node the result draws as a ring sector (a sunburst) is shaped as that sector instead (placeArc:of:); a node it draws as a circle (a circle packing) is shaped as the circle inscribed in its bounds, its label inside (placeCircleLabelsOf:)."

	| element bounds |
	element := nodeElements at: aNode.
	(result arcOf: aNode) ifNotNil: [ :arc | ^ self placeArc: arc of: aNode ].
	bounds := result boundsOf: aNode.
	element position: bounds origin.
	(aNode isLeaf not or: [ bounds extent ~= aNode extent ]) ifTrue: [ element extent: bounds extent ].
	(result isCircle: aNode) ifTrue: [
		element geometry: BlCircleGeometry new.
		self placeCircleLabelsOf: aNode ]
]

{ #category : 'private' }
LmBlocGraphBuilder >> place: anEdgeElement along: aRoute [
	"Move anEdgeElement into the element of the container of aRoute, give it a polyline through the drawn points of aRoute (its curve flattened when it is curved), put its arrowhead at the end and its label, above it, where the route puts the label. Route points are relative to the bounds of their container; when its element does not start there (a ring sector, see placeArc:of:), they are moved by the difference."

	| bounds parent shift |
	bounds := aRoute bounds.
	parent := aRoute container isGraph
		          ifTrue: [ container ]
		          ifFalse: [ nodeElements at: aRoute container ].
	shift := (aRoute container isGraph or: [ (result arcOf: aRoute container) isNil ])
		         ifTrue: [ 0 @ 0 ]
		         ifFalse: [ (result absoluteBoundsOf: aRoute container) origin - (self elementOriginOf: aRoute container) ].
	anEdgeElement parent == parent ifFalse: [
		anEdgeElement removeFromParent.
		parent addChild: anEdgeElement ].
	anEdgeElement
		geometry: (BlPolylineGeometry vertices: (aRoute drawnPoints collect: [ :each | each - bounds origin ]));
		position: bounds origin + shift;
		extent: (bounds extent max: 1 @ 1).
	arrowheadElements at: aRoute edge ifPresent: [ :arrowhead | self placeArrowhead: arrowhead of: anEdgeElement along: aRoute ].
	labelElements at: aRoute edge ifPresent: [ :label |
		label parent == parent ifFalse: [
			label removeFromParent.
			parent addChild: label ].
		label position: aRoute labelBounds origin + shift ]
]

{ #category : 'private' }
LmBlocGraphBuilder >> placeArc: anArc of: aNode [
	"Shape the element of aNode as anArc (BlAnnulusSectorGeometry): the element is the square around the outer circle of anArc, placed in the element of the parent of aNode, and its own children other than node elements (a label) are hidden, since they would sit at a corner of the square."

	| element |
	element := nodeElements at: aNode.
	element
		position: (self elementOriginOf: aNode) - (self elementOriginOf: aNode parent);
		extent: (2 * anArc outerRadius) asPoint;
		geometry: (BlAnnulusSectorGeometry new
			 startAngle: anArc startAngle;
			 endAngle: anArc endAngle;
			 innerRadius: (anArc outerRadius > 0
				  ifTrue: [ anArc innerRadius / anArc outerRadius ]
				  ifFalse: [ 0 ]);
			 outerRadius: 1;
			 yourself).
	element children do: [ :each | (nodeElements includes: each) ifFalse: [ each visibility: BlVisibility hidden ] ]
]

{ #category : 'private' }
LmBlocGraphBuilder >> placeArrowhead: anArrowheadElement of: anEdgeElement along: aRoute [
	"Make anArrowheadElement a triangle whose tip is the end of aRoute and which points along its last segment, in the coordinates of anEdgeElement. A route without length gets no arrowhead."

	| direction tip back side vertices box |
	direction := aRoute endDirection.
	direction isZero ifTrue: [ ^ anArrowheadElement removeFromParent ].
	anArrowheadElement parent == anEdgeElement ifFalse: [ anEdgeElement addChild: anArrowheadElement ].
	tip := aRoute points last - aRoute bounds origin.
	back := tip - (direction * arrowheadExtent x).
	side := direction y negated @ direction x * (arrowheadExtent y / 2).
	vertices := {
		            tip.
		            (back + side).
		            (back - side) }.
	box := Rectangle encompassing: vertices.
	anArrowheadElement
		geometry: (BlPolygonGeometry vertices: (vertices collect: [ :each | each - box origin ]));
		position: box origin;
		extent: box extent
]

{ #category : 'private' }
LmBlocGraphBuilder >> placeCircleLabelsOf: aNode [
	"Fit the labels of the element of aNode, drawn as a circle, inside its circle; a label that does not fit is hidden (placeLeafLabelsOf:in:, placeContainerLabelsOf:in:)."

	| element |
	element := nodeElements at: aNode.
	element clipChildren: true.
	aNode isLeaf
		ifTrue: [ self placeLeafLabelsOf: element in: (result boundsOf: aNode) width ]
		ifFalse: [ self placeContainerLabelsOf: element in: (result boundsOf: aNode) width ]
]

{ #category : 'private' }
LmBlocGraphBuilder >> placeContainerLabelsOf: anElement in: aDiameter [
	"The labels of anElement, a compound node drawn as a circle of aDiameter, are laid by its shape at its top-left corner, outside the circle: move them once into a holder as large as anElement, centered at its top, each as high as the circle is wide enough for it, hidden when it is wider than the circle."

	| holder |
	holder := anElement childWithId: #lmCircleLabels ifNone: [ self newCircleLabelHolderIn: anElement ].
	holder children do: [ :each |
		(self topOfLabel: (self labelWidthOf: each) inCircleOf: aDiameter)
			ifNil: [ each visibility: BlVisibility hidden ]
			ifNotNil: [ :top |
				each visibility: BlVisibility visible.
				each constraintsDo: [ :c | c margin: (BlInsets top: top) ] ] ]
]

{ #category : 'private' }
LmBlocGraphBuilder >> placeLeafLabelsOf: anElement in: aDiameter [
	"Center the labels of anElement, a leaf drawn as a circle of aDiameter, and show each only when it is narrower than the circle and the circle larger than a line of text."

	anElement children do: [ :each |
		(self isLabelElement: each) ifTrue: [
			(anElement layout isKindOf: BlFrameLayout) ifTrue: [
				each constraintsDo: [ :c |
					c frame horizontal alignCenter.
					c frame vertical alignCenter ] ].
			each visibility: ((aDiameter >= self smallestLabeledCircle and: [ (self labelWidthOf: each) <= (aDiameter - 4) ])
				 ifTrue: [ BlVisibility visible ]
				 ifFalse: [ BlVisibility hidden ]) ] ]
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> previousResult: anLmLayoutResult [
	"Lay the graph out from anLmLayoutResult, a result of an earlier graph, so that the nodes kept since stay close to where they were (LmGraph>>computeLayoutFrom:); nil, the default, lays it out from scratch."

	previousResult := anLmLayoutResult
]

{ #category : 'building' }
LmBlocGraphBuilder >> relayout [
	"Measure the leaf elements and the edge labels again, lay the graph out (from the previous result, if given) and move the elements, forgetting the nodes a user dragged; the element of an edge the result does not show is taken out, with its label. With a transition duration, the elements then move there from the previous result, or from my last one; positions show after the next Bloc layout pass."

	| last |
	last := result.
	self stopTransition.
	graph nodes do: [ :each | each isLeaf ifTrue: [ each extent: (self measure: (nodeElements at: each)) ] ].
	labelElements keysAndValuesDo: [ :edge :label | edge labelExtent: (self measure: label) ].
	result := graph computeLayoutFrom: previousResult.
	offsets := IdentityDictionary new.
	container extent: result extent.
	graph nodes do: [ :each | self place: each ].
	graph edges do: [ :each |
		(result showsEdge: each)
			ifTrue: [ self place: (edgeElements at: each) along: (result routeOf: each) ]
			ifFalse: [
				(edgeElements at: each) removeFromParent.
				labelElements at: each ifPresent: [ :label | label removeFromParent ] ] ].
	transitionDuration ifNotNil: [
		(previousResult ifNil: [ last ]) ifNotNil: [ :from | self animateFrom: from duration: transitionDuration ] ]
]

{ #category : 'private' }
LmBlocGraphBuilder >> removeFloatingLabel [
	"Take the floating label away, if one is on show."

	floatingLabel ifNotNil: [ :element | element removeFromParent ].
	floatingLabel := nil.
	floatingNode := nil
]

{ #category : 'animating' }
LmBlocGraphBuilder >> removeGhosts [
	"Take out the elements of the nodes and edges that faded out (addGhostsFor:)."

	ghostNodes ifNotNil: [ ghostNodes do: [ :each | each removeFromParent ] ].
	ghostEdges ifNotNil: [ ghostEdges do: [ :each | each removeFromParent ] ].
	ghostNodes := OrderedDictionary new.
	ghostEdges := OrderedDictionary new
]

{ #category : 'highlighting' }
LmBlocGraphBuilder >> removeHighlight [
	"Show every element fully again."

	highlightedNode := nil.
	self dimAllBut: graph nodes asIdentitySet edges: graph edges asIdentitySet
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> result [
	"Answer the LmLayoutResult of the last build or relayout."

	^ result
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> router: aRouter [

	graph router: aRouter
]

{ #category : 'initialization' }
LmBlocGraphBuilder >> setGraph: aGraph [

	graph := aGraph.
	nodeShape := [ :model |
		             | extent |
		             extent := (graph nodeFor: model) extent.
		             (extent x >= 1 and: [ extent y >= 1 ])
			             ifTrue: [ self nodeElementLabeled: model asString extent: extent ]
			             ifFalse: [ self nodeElementLabeled: model asString ] ].
	compoundShape := [ :model | self compoundElementLabeled: model asString ]
]

{ #category : 'private' }
LmBlocGraphBuilder >> show: anElement if: aBoolean [

	anElement visibility: (aBoolean
		 ifTrue: [ BlVisibility visible ]
		 ifFalse: [ BlVisibility hidden ])
]

{ #category : 'showing' }
LmBlocGraphBuilder >> showAll [
	"Show the elements of all my nodes and edges."

	nodeElements do: [ :each | self show: each if: true ].
	graph edges do: [ :each | self edgeElementsOf: each do: [ :element | self show: element if: true ] ]
]

{ #category : 'private' }
LmBlocGraphBuilder >> showFloatingLabelOf: aNode [
	"Show the floating label of aNode above every element, beside aNode where it covers no other leaf (see LmFloatingLabels>>boundsFor:beside:avoiding:within:)."

	| element bounds obstacles |
	self removeFloatingLabel.
	element := floatingLabels newElementFor: aNode model.
	obstacles := nodeElements keys
		             select: [ :each | each isLeaf and: [ each ~~ aNode ] ]
		             thenCollect: [ :each | self movedBoundsOf: each ].
	bounds := floatingLabels
		          boundsFor: (self measure: element)
		          beside: (self movedBoundsOf: aNode)
		          avoiding: obstacles
		          within: nil.
	element position: bounds origin.
	container addChild: element.
	floatingLabel := element.
	floatingNode := aNode
]

{ #category : 'animating' }
LmBlocGraphBuilder >> showGhostsOf: aTransition at: t [
	"Place the elements of the nodes and edges aTransition holds only in its first result where it puts them at t, in the coordinates of the graph, fading."

	ghostNodes ifNil: [ ^ self ].
	ghostNodes keysAndValuesDo: [ :model :element |
		| bounds |
		bounds := aTransition absoluteBoundsOfModel: model at: t.
		element
			position: bounds origin;
			extent: bounds extent;
			opacity: (aTransition opacityOfModel: model at: t) ].
	ghostEdges keysAndValuesDo: [ :pair :element |
		| points box |
		points := aTransition absolutePointsOf: pair at: t.
		box := Rectangle encompassing: points.
		element
			geometry: (BlPolylineGeometry vertices: (points collect: [ :each | each - box origin ]));
			position: box origin;
			extent: (box extent max: 1 @ 1);
			opacity: (aTransition opacityOf: pair at: t) ]
]

{ #category : 'collapsing' }
LmBlocGraphBuilder >> showGraph: aGraph [
	"Replace the elements on show with those of aGraph, a graph with the same models as mine (another view of the same graph), laid out from my result; the nodes kept move there, with a transition duration. The new elements are created and measured apart, before they join my container: in a space, Bloc would measure them only at its next pass."

	| last fresh |
	last := result.
	self stopTransition.
	container removeChildren.
	nodeElements := IdentityDictionary new.
	edgeElements := IdentityDictionary new.
	arrowheadElements := IdentityDictionary new.
	labelElements := IdentityDictionary new.
	highlightedNode := nil.
	graph := aGraph.
	fresh := BlElement new.
	fresh layout: BlBasicLayout new.
	self createElementsIn: graph parentElement: fresh.
	graph edges do: [ :each | self createElementsOf: each ].
	graph nodes do: [ :each | each isLeaf ifTrue: [ each extent: (self measure: (nodeElements at: each)) ] ].
	labelElements keysAndValuesDo: [ :edge :label | edge labelExtent: (self measure: label) ].
	fresh children asArray do: [ :each |
		each removeFromParent.
		container addChild: each ].
	previousResult := last.
	self relayout
]

{ #category : 'showing' }
LmBlocGraphBuilder >> showOnlyIn: aRectangle [
	"Show only the elements of the nodes and edges that touch aRectangle, in the coordinates of my container: a node found by the spatial index of my result, with the nodes holding it (hiding an element hides its children, and a child may lie outside its parent, as in a partition), an edge whose route (its control points) has bounds touching aRectangle; hide the others, so they are not drawn. Does nothing while elements are not where my result puts them (see showsResult)."

	| shown |
	(result isNil or: [ self showsResult not ]) ifTrue: [ ^ self showAll ].
	shown := IdentitySet new.
	(result nodesIn: aRectangle) do: [ :each |
		| node |
		node := each.
		[ node isNotNil and: [ (nodeElements includesKey: node) and: [ (shown includes: node) not ] ] ] whileTrue: [
			shown add: node.
			node := node parent ] ].
	nodeElements keysAndValuesDo: [ :node :element | self show: element if: (shown includes: node) ].
	graph edges do: [ :each |
		(result showsEdge: each) ifTrue: [
			| visible |
			visible := (Rectangle encompassing: (result absolutePointsOf: each)) intersects: aRectangle.
			self edgeElementsOf: each do: [ :element | self show: element if: visible ] ] ]
]

{ #category : 'animating' }
LmBlocGraphBuilder >> showTransition: aTransition at: t [
	"Move the elements of my graph where aTransition puts them at t (LmResultTransition): nodes by their bounds and opacity, edges along their points, my container to its extent. aTransition ends at my result; a node or an edge it holds only in its first result is shown by the element addGhostsFor: gave it, if any."

	container extent: (aTransition extentAt: t).
	self showGhostsOf: aTransition at: t.
	graph nodes do: [ :each |
		| element bounds |
		element := nodeElements at: each.
		bounds := aTransition boundsOfModel: each model at: t.
		element position: bounds origin.
		(each isLeaf not or: [ (result boundsOf: each) extent ~= each extent ]) ifTrue: [ element extent: bounds extent ].
		element opacity: (aTransition opacityOfModel: each model at: t) ].
	aTransition edgePairs do: [ :pair |
		pair second ifNotNil: [ :edge |
			edgeElements at: edge ifPresent: [ :element |
				| route origin |
				route := result routeOf: edge.
				origin := route container isGraph
					          ifTrue: [ 0 @ 0 ]
					          ifFalse: [ (aTransition absoluteBoundsOfModel: route container model at: t) origin ].
				self place: element along: (t = 1
					 ifTrue: [ route ]
					 ifFalse: [
						 LmEdgeRoute
							 edge: edge
							 points: ((aTransition absolutePointsOf: pair at: t) collect: [ :each | each - origin ])
							 container: route container ]).
				element opacity: (aTransition opacityOf: pair at: t) ] ] ]
]

{ #category : 'picking' }
LmBlocGraphBuilder >> showsResult [
	"Answer whether my elements are where my result puts them: no node dragged alone, no transition playing."

	^ offsets isEmptyOrNil and: [ transitionAnimation isNil or: [ transitionAnimation isRunning not ] ]
]

{ #category : 'private' }
LmBlocGraphBuilder >> smallestLabeledCircle [
	"Answer the diameter under which a leaf drawn as a circle hides its label: about a line of text."

	^ 14
]

{ #category : 'animating' }
LmBlocGraphBuilder >> stopTransition [
	"Stop the transition running, if any; its steps no longer move my elements."

	| animation |
	animation := transitionAnimation.
	transitionAnimation := nil.
	animation ifNotNil: [ animation isRunning ifTrue: [ animation stop ] ].
	self removeGhosts
]

{ #category : 'collapsing' }
LmBlocGraphBuilder >> toggleCollapsed: aModel [
	"Collapse the compound node of aModel, or expand it when collapsed, and draw the graph again from the drawing on show."

	fullGraph ifNil: [ fullGraph := graph ].
	collapsedModels ifNil: [ collapsedModels := Set new ].
	(collapsedModels includes: aModel)
		ifTrue: [ collapsedModels remove: aModel ]
		ifFalse: [ collapsedModels add: aModel ].
	self showGraph: (fullGraph collapsing: collapsedModels)
]

{ #category : 'private' }
LmBlocGraphBuilder >> topOfLabel: aWidth inCircleOf: aDiameter [
	"Answer how far below the top of a circle of aDiameter a label of aWidth, centered, fits between the borders of the circle; nil when it is wider than the circle."

	| radius half |
	radius := aDiameter / 2.
	half := aWidth / 2 + 2.
	half >= radius ifTrue: [ ^ nil ].
	^ radius - (radius squared - half squared) sqrt + 1 max: 3
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> transitionDuration: aDuration [
	"Animate each layout after the first, over aDuration: from the previous result given (previousResult:), or else from my own last result (relayout), to the new one (animateFrom:duration:). nil, the default, moves the elements at once."

	transitionDuration := aDuration
]
