"
I edit a layout parameter with a drop list of the layout classes a user can choose (`LmLayout class>>namedLayoutClasses`). Choosing a class sets a new layout of that class, with its default parameters; choosing the class of the current layout keeps it. An inheritable parameter (`LmParameter>>beInheritable`, the layout of a box) also offers Inherited first (`LmInheritedLayout`), the layout of the parent. I also hold one editor per parameter of the layout my parameter holds (`nestedEditors`), so a layout made of layouts (`LmComponentsLayout`) can be tuned at every depth. See `LmParameterPresenter` for what all editors share.

## Examples

```
LmLayoutParameterPresenter exampleGraphLayout
```

## Design Rationale

- **I create the nested editors, I do not show them.** My own layout is my label and drop list; the owner decides where the nested editors go. `LmLayoutStudioPresenter` shows them as the rows under mine in its tree table.
- **A nested change is my change.** A nested editor changes the layout I hold, not my parameter; still, I evaluate my change action with that layout, so that whoever watches me hears of changes at any depth without watching every editor.
- **Choices are watched once set** (`configureInput`): setting the items of a drop list selects the first one, which would otherwise replace the layout being edited.
- **New nested editors per new layout.** When my parameter takes a layout of another class, I create new nested editors (`updateAfterValueChange`); the previous ones are dropped with the previous layout.
"
Class {
	#name : 'LmLayoutParameterPresenter',
	#superclass : 'LmParameterPresenter',
	#instVars : [
		'nestedEditors'
	],
	#category : 'Laymina-Spec2-Parameters',
	#package : 'Laymina-Spec2',
	#tag : 'Parameters'
}

{ #category : 'examples' }
LmLayoutParameterPresenter class >> exampleGraphLayout [
	"Open an editor of the layout of a graph."

	<example>
	^ self instanceGraphLayout open
]

{ #category : 'instances' }
LmLayoutParameterPresenter class >> instanceGraphLayout [
	"An editor of the layout of a graph, which places its top-level nodes."

	<sampleInstance>
	| builder |
	builder := LmParameterFormBuilder new.
	(builder layout: #layout) label: 'Layout'.
	^ (builder editorsOn: LmGraph new) first
]

{ #category : 'initialization' }
LmLayoutParameterPresenter >> configureInput [
	"The choices leave out the layouts that size their nodes (a treemap): they lay out a container, not the level another layout gives them. An inheritable parameter offers the layout of the parent first. Choices are watched once set, since setting them selects the first one."

	| classes |
	classes := (LmLayout namedLayoutClasses reject: [ :each | each new sizesNodes ]) asArray.
	input items: (parameter isInheritable
		 ifTrue: [ { LmInheritedLayout } , classes ]
		 ifFalse: [ classes ]).
	input whenSelectedItemChangedDo: [ :each | self layoutClassChosen: each ]
]

{ #category : 'initialization' }
LmLayoutParameterPresenter >> initializeInput [

	nestedEditors := #(  ).
	input := self newDropList.
	input display: [ :each | each layoutName ]
]

{ #category : 'private' }
LmLayoutParameterPresenter >> layoutClassChosen: aClass [
	"A user chose aClass: the parameter takes a new layout of that class, unless it already holds one."

	aClass = self currentValue class ifTrue: [ ^ self ].
	self valueChanged: aClass new
]

{ #category : 'accessing' }
LmLayoutParameterPresenter >> nestedEditors [
	"Answer the editors of the parameters of the layout my parameter holds."

	^ nestedEditors
]

{ #category : 'updating' }
LmLayoutParameterPresenter >> showNestedEditors [
	"Create one editor per parameter of the layout my parameter holds. A change in one of them changes that layout, so it is a change of my value for whoever watches me."

	| builder |
	builder := LmParameterFormBuilder new.
	self currentValue class parametersOn: builder.
	nestedEditors := builder editorsOn: self currentValue instantiatedBy: [ :each | self instantiate: each ].
	nestedEditors do: [ :each | each whenValueChangedDo: [ :value | changeAction value: self currentValue ] ]
]

{ #category : 'updating' }
LmLayoutParameterPresenter >> showValue: aLayout [

	input selectItem: aLayout class.
	self showNestedEditors
]

{ #category : 'updating' }
LmLayoutParameterPresenter >> updateAfterValueChange [

	self showNestedEditors
]
