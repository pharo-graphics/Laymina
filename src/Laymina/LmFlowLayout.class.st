"
I put nodes from left to right, in level order, starting a new row when the current one would get wider than `maximumWidth`; nodes of a row are top aligned. A node wider than the maximum gets a row of its own. See `LmLayout` for what all layouts share.

## Examples

```
LmFlowLayout exampleCollectionHierarchy
```

## Design Rationale

- Unlike `LmGridLayout`, rows do not share column widths: nodes are packed as text words are.
- Edges are ignored.

## Usage

Created by users, used as any `LmLayout`.
"
Class {
	#name : 'LmFlowLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'gap',
		'maximumWidth'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmFlowLayout class >> description [

	^ 'Puts the nodes from left to right, in their order, starting a new row when the current one would get wider than the maximum width.'
]

{ #category : 'instances' }
LmFlowLayout class >> instanceNarrow [
	"A flow wrapping rows at 200."

	<sampleInstance>
	^ self new
		  maximumWidth: 200;
		  yourself
]

{ #category : 'describing' }
LmFlowLayout class >> layoutName [

	^ 'Flow'
]

{ #category : 'describing' }
LmFlowLayout class >> parameters [

	^ super parameters , {
		  ((LmParameter number: #gap)
			   label: 'Gap';
			   default: 10;
			   minimum: 0;
			   help: 'Space between two nodes of a row and between two rows.';
			   yourself).
		  ((LmParameter number: #maximumWidth)
			   label: 'Maximum width';
			   default: 400;
			   minimum: 0;
			   help: 'A row is wrapped before it gets wider than this; a node wider than this gets a row of its own.';
			   yourself) }
]

{ #category : 'accessing' }
LmFlowLayout >> gap [

	^ gap
]

{ #category : 'accessing' }
LmFlowLayout >> gap: aNumber [

	gap := aNumber
]

{ #category : 'accessing' }
LmFlowLayout >> maximumWidth [

	^ maximumWidth
]

{ #category : 'accessing' }
LmFlowLayout >> maximumWidth: aNumber [

	maximumWidth := aNumber
]

{ #category : 'placing' }
LmFlowLayout >> place: aLevel [
	"Nodes of a row are top aligned."

	| placement x y rowHeight |
	placement := LmPlacement on: aLevel.
	x := 0.
	y := 0.
	rowHeight := 0.
	aLevel nodes do: [ :each |
		| extent |
		extent := aLevel extentOf: each.
		(x > 0 and: [ x + extent x > maximumWidth ]) ifTrue: [
			x := 0.
			y := y + rowHeight + gap.
			rowHeight := 0 ].
		placement at: each put: x @ y.
		x := x + extent x + gap.
		rowHeight := rowHeight max: extent y ].
	^ placement
]
