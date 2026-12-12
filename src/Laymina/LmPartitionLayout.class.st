"
I lay out the nodes of a container and all the nodes below them as an icicle (d3's `partition`): each depth of the nesting is a band across my `extent`, and each node takes a part of its band proportional to its weight, right below (or beside) the part of its parent. The hierarchy and the weights show at once, and every node keeps a whole box, unlike in a treemap where parents are covered by their children. Edges are ignored for placement, and hidden unless `showEdges` is set. See `LmLayout` for what all layouts share.

```
   +-------------------------------+    depth 0: the top nodes
   | Collection (6)                |
   +-------------------+-----------+    depth 1: their children,
   | Sequenceable (4)  | Hashed(2) |    under their parent, sized
   +---------+---------+-----+-----+    by weight
   | Ordered | Arrayed | Set | Dict|    depth 2
   +---------+---------+-----+-----+
```

## Examples

```
LmPartitionLayout exampleNestedPackages.
LmBlocGraphBuilder examplePartition
```

## Design Rationale

- **I size the nodes,** as `LmTreeMapLayout` does: I answer true to `sizesNodes` and give the bounds of the whole subtree of my container (`boundsOfDescendantsOf:from:into:`). The layouts of the descendants are not used.
- **The hierarchy is the nesting of the graph,** as for the treemap, so a graph built with `LmGraph>>nodes:extent:children:` can be shown either way. A child is placed outside the box of its parent, in the next band: its bounds are still relative to its parent, so it moves with it.
- **Weights are given for leaves only** (`weight:`, 1 by default); a node with children weighs the sum of their weights, so children exactly cover the span of their parent.
- **Bands have equal thickness**, the depth of the deepest leaf deciding how many there are; `gap` separates bands and neighbors. A node's span includes the gap after it, so the last child ends where its parent ends.
- **The same partition makes a sunburst** by mapping the span to an angle and the depth to a radius; that is a separate layout, since its nodes are arcs, not boxes.
- I cannot place a level for another layout: `place:` signals an error.

## Usage

1. Users create me (`LmPartitionLayout new`), set my extent, direction and weight block, and give me to a container with `LmNodeContainer>>layout:`, usually the graph.
2. My parameters, described by `parameters`: `extent` (600 @ 400); `direction` (#topDown: depth goes down, the top nodes in the top band; #leftRight: depth goes right); `gap` (1); `showEdges` (false). `weight:` is not a parameter: a block cannot be edited in a form.
3. `LmLayoutEngine>>layOut:` sends me `boundsOfDescendantsOf:from:into:`; the container then takes my extent and its padding around it.
4. `LmBlocGraphBuilder>>place:` gives the elements the extents I computed.

## Invariants and Assumptions

- Nodes have no extent of their own here, and their padding is ignored: children are not drawn inside their parent.
- A node of weight 0 (or less) gets an empty span.
"
Class {
	#name : 'LmPartitionLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'extent',
		'weight',
		'direction',
		'gap',
		'showEdges'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'samples' }
LmPartitionLayout class >> collectionBoxes [
	"Answer a small part of the Collection hierarchy, as box model -> the models of its children."

	^ {
		  (#Collection -> #( #SequenceableCollection #HashedCollection )).
		  (#SequenceableCollection -> #( #OrderedCollection #ArrayedCollection )).
		  (#ArrayedCollection -> #( #Array #String )).
		  (#HashedCollection -> #( #Set #Dictionary )) }
]

{ #category : 'describing' }
LmPartitionLayout class >> description [

	^ 'One band per depth of the nesting; each node takes a part of its band proportional to its weight, under the part of its parent (icicle, d3 partition). Edges are ignored.'
]

{ #category : 'examples' }
LmPartitionLayout class >> exampleNestedPackages [
	"Inspect packages holding classes laid out as an icicle: packages in the top band, their classes below."

	<example>
	| graph |
	graph := LmGraph instanceNestedPackages.
	graph layout: self instanceSmall.
	^ graph computeLayout inspect
]

{ #category : 'instances' }
LmPartitionLayout class >> instanceSmall [
	"A partition filling 300 @ 200 from top to bottom, each leaf weighing 1."

	<sampleInstance>
	^ self new
		  extent: 300 @ 200;
		  yourself
]

{ #category : 'describing' }
LmPartitionLayout class >> layoutName [

	^ 'Partition (icicle)'
]

{ #category : 'describing' }
LmPartitionLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder point: #extent)
		label: 'Extent';
		default: 600 @ 400;
		help: 'Width and height of the rectangle the bands fill.'.
	(aBuilder choice: #direction)
		label: 'Direction';
		choices: #( #topDown #leftRight );
		default: #topDown;
		help:
			'topDown: the top nodes in the top band, deeper nodes below; leftRight: the top nodes on the left, deeper nodes to the right.'.
	(aBuilder number: #gap)
		label: 'Gap';
		default: 1;
		help: 'Space between two bands and between two neighbors in a band.'.
	(aBuilder boolean: #showEdges)
		label: 'Show edges';
		default: false;
		help: 'Draw the edges between the nodes; the bands already show the hierarchy.'
]

{ #category : 'samples' }
LmPartitionLayout class >> sampleCollections [

	<layoutSample>
	^ self newSample
		  name: 'Collections, icicle';
		  description: 'Part of the Collection hierarchy, one band per depth, each class weighted by its number of methods.';
		  nodes: #( #Collection );
		  boxes: self collectionBoxes;
		  parameters: {
			  (#extent -> (900 @ 300)).
			  (#weight -> [ :model | LmTreeMapLayout methodCounts at: model ifAbsent: [ 1 ] ]) };
		  yourself
]

{ #category : 'samples' }
LmPartitionLayout class >> sampleCollectionsLeftRight [

	<layoutSample>
	^ self sampleCollections
		  name: 'Collections, icicle left to right';
		  description: 'The same hierarchy with depth going right, as a file explorer would.';
		  parameters: {
			  (#extent -> (600 @ 500)).
			  (#direction -> #leftRight).
			  (#weight -> [ :model | LmTreeMapLayout methodCounts at: model ifAbsent: [ 1 ] ]) };
		  yourself
]

{ #category : 'describing' }
LmPartitionLayout class >> usesEdges [

	^ false
]

{ #category : 'placing' }
LmPartitionLayout >> boundsOfDescendantsOf: aContainer from: aPreviousResult into: aResult [
	"Answer the bounds of every node below aContainer, each relative to its parent: one band per depth, each node a part of its band proportional to its weight, within the span of its parent (LmPartitionRun). A span includes the gap after its node."

	| run spans band breadth absolute bounds |
	run := LmPartitionRun on: aContainer weight: weight.
	spans := run spans.
	bounds := IdentityDictionary new.
	spans ifEmpty: [ ^ bounds ].
	band := (self depthLength - (run depth - 1 * gap)) asFloat / run depth max: 0.
	breadth := (self breadthLength + gap) asFloat.
	absolute := IdentityDictionary new.
	spans keysAndValuesDo: [ :node :span |
		absolute at: node put: ((self
			  boxFrom: span first * breadth
			  length: (span second - span first * breadth - gap max: 0)
			  depthFrom: span third * (band + gap)
			  length: band) translateBy: aContainer padding asPoint) ].
	absolute keysAndValuesDo: [ :node :box |
		bounds at: node put: (box translateBy: (absolute at: node parent ifAbsent: [ 0 @ 0 corner: 0 @ 0 ]) origin negated) ].
	^ bounds
]

{ #category : 'private' }
LmPartitionLayout >> boxFrom: aBreadthStart length: aBreadthLength depthFrom: aDepthStart length: aDepthLength [
	"Answer the rectangle of a node from its place along the breadth of a band and across the bands, following my direction."

	^ direction = #leftRight
		  ifTrue: [ aDepthStart @ aBreadthStart extent: aDepthLength @ aBreadthLength ]
		  ifFalse: [ aBreadthStart @ aDepthStart extent: aBreadthLength @ aDepthLength ]
]

{ #category : 'private' }
LmPartitionLayout >> breadthLength [
	"Answer the length of my extent along a band."

	^ direction = #leftRight
		  ifTrue: [ extent y ]
		  ifFalse: [ extent x ]
]

{ #category : 'private' }
LmPartitionLayout >> depthLength [
	"Answer the length of my extent across the bands."

	^ direction = #leftRight
		  ifTrue: [ extent x ]
		  ifFalse: [ extent y ]
]

{ #category : 'accessing' }
LmPartitionLayout >> direction [

	^ direction
]

{ #category : 'accessing' }
LmPartitionLayout >> direction: aSymbol [
	"#topDown: the top nodes in the top band, deeper nodes below; #leftRight: the top nodes in the left band, deeper nodes to the right."

	direction := aSymbol
]

{ #category : 'accessing' }
LmPartitionLayout >> extent [
	"Answer the extent of the rectangle my bands fill."

	^ extent
]

{ #category : 'accessing' }
LmPartitionLayout >> extent: aPoint [

	extent := aPoint
]

{ #category : 'accessing' }
LmPartitionLayout >> gap [

	^ gap
]

{ #category : 'accessing' }
LmPartitionLayout >> gap: aNumber [
	"The space between two bands and between two neighbors in a band."

	gap := aNumber
]

{ #category : 'initialization' }
LmPartitionLayout >> initialize [

	super initialize.
	extent := 600 @ 400.
	direction := #topDown.
	gap := 1.
	showEdges := false.
	weight := [ :model | 1 ]
]

{ #category : 'placing' }
LmPartitionLayout >> laidOutExtent [
	"Answer my extent: my bands fill it whatever the nodes."

	^ extent
]

{ #category : 'placing' }
LmPartitionLayout >> place: aLevel [
	"I decide the extents of the nodes, which a placement cannot do: LmLayoutEngine sends me boundsOfDescendantsOf:from:into: instead."

	^ self error: 'A partition sizes its nodes: give it to a container (LmNodeContainer>>layout:), not to another layout.'
]

{ #category : 'accessing' }
LmPartitionLayout >> showEdges [

	^ showEdges
]

{ #category : 'accessing' }
LmPartitionLayout >> showEdges: aBoolean [

	showEdges := aBoolean
]

{ #category : 'testing' }
LmPartitionLayout >> showsEdges [

	^ showEdges
]

{ #category : 'testing' }
LmPartitionLayout >> sizesNodes [

	^ true
]

{ #category : 'accessing' }
LmPartitionLayout >> weight [

	^ weight
]

{ #category : 'accessing' }
LmPartitionLayout >> weight: aBlock [
	"aBlock answers the weight of the model of a leaf; a node with children weighs the sum of their weights. Each leaf weighs 1 by default."

	weight := aBlock
]
