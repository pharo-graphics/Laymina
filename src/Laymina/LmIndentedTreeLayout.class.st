"
I lay out the edges of a level as an indented tree, the way a file explorer shows folders (AntV G6's indented): one node per row, in depth-first order, each child one `indent` to the right of its parent. I suit class hierarchies and file trees. See `LmForestLayout` for the spanning forest.

```
   direction #leftRight          direction #rightLeft
   [root]                                   [root]
     [a]                                [a]
       [a1]                        [a1]
       [a2]                        [a2]
     [b]                                [b]
   |--| indent                          |--| indent
```

```
   direction #bothSides                 elbows on (polyline router)
            [root]                      [root]
             |  |                         |
        +----+  +----+                    +--[a]
       [b]          [a]                   |   |
                     [a1]                 |   +--[a1]
                                          +--[b]
```

## Examples

```
LmIndentedTreeLayout exampleClasses
```

## Design Rationale

- Rows follow a depth-first walk of my spanning forest, so a subtree is always the rows right under its root, as in a file explorer; roots follow each other in the same walk.
- **Both sides** (`#bothSides`): the root is centered and children are indented from its middle, the first half of them to the right and the others to the left (as G6 does by default); each side has its own rows, starting under the root, so the drawing gets wider and shorter.
- **Elbows** (`elbows`): I give each edge of the tree two bends, down a trunk half an indent inside the parent and then sideways into the middle of the child, as waypoints. A polyline router (`LmPolylineRouter`) draws them exactly; a straight router ignores them, and `LmTaxiRouter` adds a bend along the parent's border, since it starts from the middle of a side.
- Indentation is measured from the left edge of the parent (the right edge for `#rightLeft`), not from its center: nodes of different widths keep a straight edge per depth.

## Usage

1. Users create me (`LmIndentedTreeLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters, described by `parameters`, add to those of `LmForestLayout`: `indent` (20) per depth, `verticalGap` (8) between rows, `direction` (`#leftRight`, `#rightLeft` or `#bothSides`), `elbows` (false).
3. `LmLayoutEngine` sends me `place:` once per container using me; I keep no state between two calls.
"
Class {
	#name : 'LmIndentedTreeLayout',
	#superclass : 'LmForestLayout',
	#instVars : [
		'indent',
		'verticalGap',
		'direction',
		'elbows'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmIndentedTreeLayout class >> description [

	^ 'Puts one node per row in depth-first order, each child one indent away from its parent, as a file explorer.'
]

{ #category : 'examples' }
LmIndentedTreeLayout class >> exampleClasses [
	"Inspect the indented tree of the large class tree."

	<example>
	^ self largeTreeSample graph computeLayout inspect
]

{ #category : 'instances' }
LmIndentedTreeLayout class >> instanceWideIndent [
	"An indented tree with a wide indent, to read depths at a glance."

	<sampleInstance>
	^ self new
		  indent: 40;
		  yourself
]

{ #category : 'describing' }
LmIndentedTreeLayout class >> layoutName [

	^ 'Indented tree'
]

{ #category : 'describing' }
LmIndentedTreeLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder number: #indent)
		label: 'Indent';
		default: 20;
		minimum: 0;
		help: 'Shift of a child from the edge of its parent.'.
	(aBuilder number: #verticalGap)
		label: 'Row gap';
		default: 8;
		minimum: 0;
		help: 'Space between two rows.'.
	(aBuilder choice: #direction)
		label: 'Direction';
		choices: #( #leftRight #rightLeft #bothSides );
		default: #leftRight;
		help:
			'Whether children are indented to the right of their parent, to its left, or on both sides of the root (the first half of its children on the right, the others on the left).'.
	(aBuilder boolean: #elbows)
		label: 'Elbow edges';
		default: false;
		help:
			'Bend the edges of the tree as in a file explorer: down a trunk inside the parent, then sideways into the child. Shown by a polyline router (edge routing polyline); a straight router ignores the bends.'
]

{ #category : 'samples' }
LmIndentedTreeLayout class >> sampleBothSides [

	<layoutSample>
	^ self largeTreeSample
		  name: 'Large tree, both sides';
		  description:
			  'The large tree with the root in the middle: the first half of its children indented to the right, the others to the left, each side with its own rows; edges as elbows.';
		  parameters: {
			  (#direction -> #bothSides).
			  (#elbows -> true) };
		  graphParameters: { (#router -> LmPolylineRouter new) };
		  yourself
]

{ #category : 'samples' }
LmIndentedTreeLayout class >> sampleElbows [

	<layoutSample>
	^ self largeTreeSample
		  name: 'Large tree, elbow edges';
		  description: 'The large tree as a file explorer: each edge goes down a trunk inside its parent, then sideways into the child.';
		  parameters: { (#elbows -> true) };
		  graphParameters: { (#router -> LmPolylineRouter new) };
		  yourself
]

{ #category : 'private' }
LmIndentedTreeLayout >> addElbows: aDictionary to: aPlacement [
	"Give each edge of the tree, found in aDictionary (parent -> child to where the trunk of the parent stands: #right, #left or #middle), the two bends of an elbow: down from the parent along its trunk, then sideways to the middle of the child."

	aPlacement level edges do: [ :edge |
		| pair trunk |
		pair := edge source -> edge target.
		trunk := aDictionary at: pair ifAbsent: [
			         pair := edge target -> edge source.
			         aDictionary at: pair ifAbsent: [ nil ] ].
		trunk ifNotNil: [
			| bends |
			bends := self
				         elbowFrom: pair key
				         to: pair value
				         trunk: trunk
				         in: aPlacement.
			aPlacement waypointsAt: edge put: (edge source == pair key
				 ifTrue: [ bends ]
				 ifFalse: [ bends reversed ]) ] ]
]

{ #category : 'accessing' }
LmIndentedTreeLayout >> direction [

	^ direction
]

{ #category : 'accessing' }
LmIndentedTreeLayout >> direction: aSymbol [
	"#leftRight indents children to the right of their parent, #rightLeft to the left, #bothSides puts the root in the middle with the first half of its children indented to the right and the others to the left."

	direction := aSymbol
]

{ #category : 'private' }
LmIndentedTreeLayout >> elbowFrom: aParent to: aChild trunk: aSymbol in: aPlacement [
	"Answer the two bends of the elbow from aParent to aChild: on the trunk, at the bottom of aParent and at the height of the middle of aChild. The trunk is half an indent inside the parent, from the side its children grow from: its left edge (#right), its right edge (#left), or toward aChild from its middle (#middle, a root with children on both sides)."

	| parent child x |
	parent := aPlacement boundsOf: aParent.
	child := aPlacement boundsOf: aChild.
	x := aSymbol = #right
		     ifTrue: [ parent left + (indent / 2) ]
		     ifFalse: [
			     aSymbol = #left
				     ifTrue: [ parent right - (indent / 2) ]
				     ifFalse: [ parent center x + (indent / 2 * (child center x - parent center x) sign) ] ].
	^ {
		  (x @ parent bottom).
		  (x @ child center y) }
]

{ #category : 'accessing' }
LmIndentedTreeLayout >> elbows [

	^ elbows
]

{ #category : 'accessing' }
LmIndentedTreeLayout >> elbows: aBoolean [
	"Set whether the edges of the tree bend as in a file explorer: down a trunk half an indent inside the parent, then sideways into the middle of the child. I give the bends as waypoints, which polyline and taxi routers follow; a straight router ignores them."

	elbows := aBoolean
]

{ #category : 'accessing' }
LmIndentedTreeLayout >> indent [

	^ indent
]

{ #category : 'accessing' }
LmIndentedTreeLayout >> indent: aNumber [

	indent := aNumber
]

{ #category : 'initialization' }
LmIndentedTreeLayout >> initialize [

	super initialize.
	indent := 20.
	verticalGap := 8.
	direction := #leftRight.
	elbows := false
]

{ #category : 'placing' }
LmIndentedTreeLayout >> place: aLevel [
	"Put one node per row, in a depth-first walk of my spanning forest, each one indent further than its parent; with both sides, each side of a root has its own rows under the root. Roots are stacked."

	| placement forest top trunks visit |
	placement := LmPlacement on: aLevel.
	aLevel isEmpty ifTrue: [ ^ placement ].
	forest := self forestOf: aLevel.
	trunks := Dictionary new.
	visit := self walkOf: forest into: placement trunks: trunks.
	top := 0.
	forest roots do: [ :root |
		| extent rowTop bottom |
		extent := aLevel extentOf: root.
		placement at: root put: (self rootLeftOf: extent x) @ top.
		rowTop := top + extent y + verticalGap.
		bottom := rowTop.
		(self sidesOf: (forest childrenOf: root)) keysAndValuesDo: [ :side :children |
			bottom := bottom max: (children inject: rowTop into: [ :next :each |
				           trunks at: root -> each put: (self rootTrunkFor: side).
				           visit
					           value: each
					           value: 1
					           value: side
					           value: next ]) ].
		top := bottom ].
	elbows ifTrue: [ self addElbows: trunks to: placement ].
	^ placement
]

{ #category : 'private' }
LmIndentedTreeLayout >> rootLeftOf: aWidth [
	"Answer the left of a root of width aWidth: its children are indented from its left edge (#leftRight), its right edge (#rightLeft) or its middle (#bothSides), which stands at 0."

	direction = #rightLeft ifTrue: [ ^ aWidth negated ].
	direction = #bothSides ifTrue: [ ^ aWidth / 2 negated ].
	^ 0
]

{ #category : 'private' }
LmIndentedTreeLayout >> rootTrunkFor: aSide [
	"Answer where the trunk of a root stands for its children on aSide: its middle with both sides, otherwise the edge its children grow from."

	^ direction = #bothSides
		  ifTrue: [ #middle ]
		  ifFalse: [ aSide ]
]

{ #category : 'private' }
LmIndentedTreeLayout >> sidesOf: aCollectionOfChildren [
	"Answer the children of a root on each side (#right, #left): all on one side, or with both sides the first half on the right and the others on the left."

	| half |
	direction = #leftRight ifTrue: [ ^ { (#right -> aCollectionOfChildren) } asOrderedDictionary ].
	direction = #rightLeft ifTrue: [ ^ { (#left -> aCollectionOfChildren) } asOrderedDictionary ].
	half := aCollectionOfChildren size + 1 // 2.
	^ {
		  (#right -> (aCollectionOfChildren first: half)).
		  (#left -> (aCollectionOfChildren allButFirst: half)) } asOrderedDictionary
]

{ #category : 'accessing' }
LmIndentedTreeLayout >> verticalGap [

	^ verticalGap
]

{ #category : 'accessing' }
LmIndentedTreeLayout >> verticalGap: aNumber [

	verticalGap := aNumber
]

{ #category : 'private' }
LmIndentedTreeLayout >> walkOf: aForest into: aPlacement trunks: aDictionary [
	"Answer a block placing a node of aForest and its subtree on one side, one row each from a top, recording the trunk of each edge in aDictionary (parent -> child to side); the block answers the top of the row after the subtree."

	| visit |
	visit := nil.
	visit := [ :node :depth :side :rowTop |
		         | extent |
		         extent := aPlacement extentOf: node.
		         aPlacement at: node put: (side = #left
			          ifTrue: [ (depth * indent) negated - extent x ]
			          ifFalse: [ depth * indent ]) @ rowTop.
		         (aForest childrenOf: node) inject: rowTop + extent y + verticalGap into: [ :next :each |
			         aDictionary at: node -> each put: side.
			         visit
				         value: each
				         value: depth + 1
				         value: side
				         value: next ] ].
	^ visit
]
