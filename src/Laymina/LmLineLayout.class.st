"
I put nodes one after the other along an axis, in level order, with a gap between them, and align them across the axis on their start, center or end. My subclasses choose the axis. See `LmLayout` for what all layouts share.

## Examples

```
LmHorizontalLineLayout exampleCollectionHierarchy.
LmVerticalLineLayout exampleCollectionHierarchy
```

## Design Rationale

- Both directions share one algorithm written in terms of a main and a cross axis; subclasses only map those to x and y.
- Edges are ignored: a line is about order, not connections.

## Usage

Created by users (`LmHorizontalLineLayout new gap: 5`) and used as any `LmLayout`.
"
Class {
	#name : 'LmLineLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'gap',
		'alignment'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'instances' }
LmLineLayout class >> instanceAlignedOnStart [
	"A line aligning nodes on their top (horizontal) or left (vertical) side; an abstract class answers its first concrete subclass."

	<sampleInstance>
	^ self instanceDefault
		  alignment: #start;
		  yourself
]

{ #category : 'testing' }
LmLineLayout class >> isAbstract [

	^ self == LmLineLayout
]

{ #category : 'describing' }
LmLineLayout class >> parameters [

	^ super parameters , {
		  ((LmParameter number: #gap)
			   label: 'Gap';
			   default: 10;
			   minimum: 0;
			   help: 'Space between two consecutive nodes.';
			   yourself).
		  ((LmParameter choice: #alignment)
			   label: 'Alignment';
			   choices: #( #start #center #end );
			   default: #center;
			   help: 'How nodes of different sizes line up across the line.';
			   yourself) }
]

{ #category : 'accessing' }
LmLineLayout >> alignment [

	^ alignment
]

{ #category : 'accessing' }
LmLineLayout >> alignment: aSymbol [

	alignment := aSymbol
]

{ #category : 'private' }
LmLineLayout >> crossOf: anExtent [
	"Answer the size of anExtent across my axis."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
LmLineLayout >> gap [

	^ gap
]

{ #category : 'accessing' }
LmLineLayout >> gap: aNumber [

	gap := aNumber
]

{ #category : 'private' }
LmLineLayout >> mainOf: anExtent [
	"Answer the size of anExtent along my axis."

	^ self subclassResponsibility
]

{ #category : 'private' }
LmLineLayout >> offsetOf: aSize in: aThickness [

	alignment = #start ifTrue: [ ^ 0 ].
	alignment = #end ifTrue: [ ^ aThickness - aSize ].
	^ aThickness - aSize / 2
]

{ #category : 'placing' }
LmLineLayout >> place: aLevel [
	"Put the nodes one after the other along my axis, in level order."

	| placement thickness position |
	placement := LmPlacement on: aLevel.
	thickness := aLevel nodes inject: 0 into: [ :max :each | max max: (self crossOf: (aLevel extentOf: each)) ].
	position := 0.
	aLevel nodes do: [ :each |
		| extent |
		extent := aLevel extentOf: each.
		placement at: each put: (self pointAlong: position across: (self offsetOf: (self crossOf: extent) in: thickness)).
		position := position + (self mainOf: extent) + gap ].
	^ placement
]

{ #category : 'private' }
LmLineLayout >> pointAlong: aMainCoordinate across: aCrossCoordinate [

	^ self subclassResponsibility
]
