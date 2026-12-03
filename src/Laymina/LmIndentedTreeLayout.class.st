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

## Examples

```
LmIndentedTreeLayout exampleClasses
```

## Design Rationale

- Rows follow a depth-first walk of my spanning forest, so a subtree is always the rows right under its root, as in a file explorer; roots follow each other in the same walk.
- Indentation is measured from the left edge of the parent (the right edge for `#rightLeft`), not from its center: nodes of different widths keep a straight edge per depth.

## Usage

1. Users create me (`LmIndentedTreeLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters, described by `parameters`, add to those of `LmForestLayout`: `indent` (20) per depth, `verticalGap` (8) between rows, `direction` (`#leftRight` or `#rightLeft`).
3. `LmLayoutEngine` sends me `place:` once per container using me; I keep no state between two calls.
"
Class {
	#name : 'LmIndentedTreeLayout',
	#superclass : 'LmForestLayout',
	#instVars : [
		'indent',
		'verticalGap',
		'direction'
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
	"Inspect the indented tree of the medium sample, a class hierarchy."

	<example>
	^ self sampleMedium computeLayout inspect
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
		choices: #( #leftRight #rightLeft );
		default: #leftRight;
		help: 'Whether children are indented to the right of their parent or to its left.'
]

{ #category : 'accessing' }
LmIndentedTreeLayout >> direction [

	^ direction
]

{ #category : 'accessing' }
LmIndentedTreeLayout >> direction: aSymbol [
	"#leftRight indents children to the right of their parent, #rightLeft to the left."

	direction := aSymbol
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
	direction := #leftRight
]

{ #category : 'placing' }
LmIndentedTreeLayout >> place: aLevel [
	"Put one node per row, in a depth-first walk of my spanning forest, each one indent further than its parent."

	| placement forest top visit |
	placement := LmPlacement on: aLevel.
	aLevel isEmpty ifTrue: [ ^ placement ].
	forest := self forestOf: aLevel.
	top := 0.
	visit := nil.
	visit := [ :node :depth |
		         | extent |
		         extent := aLevel extentOf: node.
		         placement at: node put: (direction = #rightLeft
			          ifTrue: [ (depth * indent) negated - extent x ]
			          ifFalse: [ depth * indent ]) @ top.
		         top := top + extent y + verticalGap.
		         (forest childrenOf: node) do: [ :each | visit value: each value: depth + 1 ] ].
	forest roots do: [ :each | visit value: each value: 0 ].
	^ placement
]

{ #category : 'accessing' }
LmIndentedTreeLayout >> verticalGap [

	^ verticalGap
]

{ #category : 'accessing' }
LmIndentedTreeLayout >> verticalGap: aNumber [

	verticalGap := aNumber
]
