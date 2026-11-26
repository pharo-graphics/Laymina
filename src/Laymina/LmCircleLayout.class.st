"
I put the nodes of a level on one circle, in level order, clockwise from `startAngle` (in degrees, -90 is the top). The radius is large enough for the diagonals of all nodes plus a `gap` between them, and never smaller than `minimumRadius`. See `LmLayout` for what all layouts share.

## Examples

```
LmCircleLayout exampleCollectionHierarchy
```

## Design Rationale

- All nodes share one circle, whatever their connected components: the order of the level is what a circle shows.
- Using node diagonals keeps nodes from overlapping whatever their orientation on the circle.

## Usage

Created by users, used as any `LmLayout`.
"
Class {
	#name : 'LmCircleLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'gap',
		'minimumRadius',
		'startAngle'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmCircleLayout class >> description [

	^ 'Puts the nodes on a circle, in their order, clockwise. The radius grows with the size and the number of the nodes so that they do not overlap.'
]

{ #category : 'instances' }
LmCircleLayout class >> instanceLarge [
	"A circle of radius 150 at least, starting on the right."

	<sampleInstance>
	^ self new
		  minimumRadius: 150;
		  startAngle: 0;
		  yourself
]

{ #category : 'describing' }
LmCircleLayout class >> layoutName [

	^ 'Circle'
]

{ #category : 'describing' }
LmCircleLayout class >> parameters [

	^ super parameters , {
		  ((LmParameter number: #gap)
			   label: 'Gap';
			   default: 10;
			   minimum: 0;
			   help: 'Space left between two neighbor nodes along the circle.';
			   yourself).
		  ((LmParameter number: #minimumRadius)
			   label: 'Minimum radius';
			   default: 0;
			   minimum: 0;
			   help: 'The circle is never smaller than this, even with few nodes.';
			   yourself).
		  ((LmParameter number: #startAngle)
			   label: 'Start angle';
			   default: -90;
			   help: 'Angle in degrees of the first node; -90 puts it at the top, the next ones follow clockwise.';
			   yourself) }
]

{ #category : 'accessing' }
LmCircleLayout >> gap [

	^ gap
]

{ #category : 'accessing' }
LmCircleLayout >> gap: aNumber [

	gap := aNumber
]

{ #category : 'accessing' }
LmCircleLayout >> minimumRadius [

	^ minimumRadius
]

{ #category : 'accessing' }
LmCircleLayout >> minimumRadius: aNumber [

	minimumRadius := aNumber
]

{ #category : 'placing' }
LmCircleLayout >> place: aLevel [
	"All nodes share one circle, whatever their components."

	| placement radius step |
	placement := LmPlacement on: aLevel.
	radius := self radiusFor: aLevel.
	step := Float twoPi / aLevel size.
	aLevel nodes doWithIndex: [ :each :index |
		| angle |
		angle := startAngle degreesToRadians + (index - 1 * step).
		placement centerAt: each put: angle cos @ angle sin * radius ].
	^ placement
]

{ #category : 'placing' }
LmCircleLayout >> radiusFor: aLevel [
	"Answer a radius whose circumference holds the diagonals of all nodes plus a gap between each of them."

	| length |
	aLevel size < 2 ifTrue: [ ^ minimumRadius ].
	length := aLevel nodes inject: 0 into: [ :sum :each | sum + (aLevel extentOf: each) r + gap ].
	^ minimumRadius max: length / Float twoPi
]

{ #category : 'accessing' }
LmCircleLayout >> startAngle [

	^ startAngle
]

{ #category : 'accessing' }
LmCircleLayout >> startAngle: aNumber [

	startAngle := aNumber
]
