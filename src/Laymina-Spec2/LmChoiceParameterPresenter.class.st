"
I edit a choice parameter with a drop list of its choices, shown as their names. See `LmParameterPresenter` for what all editors share.

## Examples

```
LmChoiceParameterPresenter exampleTreeOrientation
```

## Implementation Notes

- My drop list is watched once its choices are set (`configureInput`): setting them selects the first one, which would otherwise replace the current value of the edited object.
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
	^ (LmParameterFormBuilder editorsOf: LmTreeLayout new) detect: [ :each | each parameter selector = #orientation ]
]

{ #category : 'initialization' }
LmChoiceParameterPresenter >> configureInput [
	"Choices are watched once set, since setting them selects the first one, which is not the current value."

	input items: parameter choices.
	input whenSelectedItemChangedDo: [ :each | self valueChanged: each ]
]

{ #category : 'initialization' }
LmChoiceParameterPresenter >> initializeInput [

	input := self newDropList.
	input display: [ :each | each asString ]
]

{ #category : 'updating' }
LmChoiceParameterPresenter >> showValue: aSymbol [

	input selectItem: aSymbol
]
