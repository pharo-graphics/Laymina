"
I edit a point parameter with two float inputs, x and y, side by side in my `input`. Each input sets a new point combining its number with the other one. See `LmParameterPresenter` for what all editors share.

## Examples

```
LmPointParameterPresenter exampleNodeExtent
```
"
Class {
	#name : 'LmPointParameterPresenter',
	#superclass : 'LmParameterPresenter',
	#instVars : [
		'xInput',
		'yInput'
	],
	#category : 'Laymina-Spec2-Parameters',
	#package : 'Laymina-Spec2',
	#tag : 'Parameters'
}

{ #category : 'examples' }
LmPointParameterPresenter class >> exampleNodeExtent [
	"Open an editor of the extent of a node."

	<example>
	^ self instanceNodeExtent open
]

{ #category : 'instances' }
LmPointParameterPresenter class >> instanceNodeExtent [
	"An editor of the extent of a node: any object with a point getter and setter can be edited."

	<sampleInstance>
	^ self
		  for: ((LmParameter point: #extent)
			   label: 'Extent';
			   yourself)
		  on: (LmGraph new addNode: #a extent: 40 @ 20)
]

{ #category : 'accessing' }
LmPointParameterPresenter class >> kind [

	^ #point
]

{ #category : 'initialization' }
LmPointParameterPresenter >> initializeInput [

	xInput := self newNumberInput
		          beFloat;
		          yourself.
	yInput := self newNumberInput
		          beFloat;
		          yourself.
	xInput whenNumberChangedDo: [ :number | self valueChanged: number @ yInput number ].
	yInput whenNumberChangedDo: [ :number | self valueChanged: xInput number @ number ].
	input := self newPresenter.
	input layout: (SpBoxLayout newLeftToRight
		 spacing: 4;
		 add: xInput;
		 add: yInput;
		 yourself)
]

{ #category : 'updating' }
LmPointParameterPresenter >> showValue: aPoint [

	xInput number: aPoint x.
	yInput number: aPoint y
]
