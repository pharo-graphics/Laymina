"
I edit a choice parameter with a drop list of its choices, shown as their names. See `LmParameterPresenter` for what all editors share.

## Examples

```
LmChoiceParameterPresenter exampleTreeOrientation
```
"
Class {
	#name : 'LmChoiceParameterPresenter',
	#superclass : 'LmParameterPresenter',
	#category : 'Laymina-Spec2-Parameters',
	#package : 'Laymina-Spec2',
	#tag : 'Parameters'
}

{ #category : 'examples' }
LmChoiceParameterPresenter class >> exampleTreeOrientation [
	"Open an editor of the orientation of a tree layout."

	<example>
	^ self instanceTreeOrientation open
]

{ #category : 'instances' }
LmChoiceParameterPresenter class >> instanceTreeOrientation [
	"An editor of the orientation of a tree layout."

	<sampleInstance>
	^ self for: (LmTreeLayout parameters detect: [ :each | each selector = #orientation ]) on: LmTreeLayout new
]

{ #category : 'accessing' }
LmChoiceParameterPresenter class >> kind [

	^ #choice
]

{ #category : 'initialization' }
LmChoiceParameterPresenter >> configureInput [

	input items: parameter choices
]

{ #category : 'initialization' }
LmChoiceParameterPresenter >> initializeInput [

	input := self newDropList.
	input display: [ :each | each asString ].
	input whenSelectedItemChangedDo: [ :each | self valueChanged: each ]
]

{ #category : 'updating' }
LmChoiceParameterPresenter >> showValue: aSymbol [

	input selectItem: aSymbol
]
